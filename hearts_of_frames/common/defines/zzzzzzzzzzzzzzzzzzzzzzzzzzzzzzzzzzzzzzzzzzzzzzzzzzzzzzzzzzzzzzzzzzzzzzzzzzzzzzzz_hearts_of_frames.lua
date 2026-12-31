-- Hearts of Frames V  --  engine cost reduction for Hearts of Iron IV
--
-- HOW IT WORKS
-- This file is named so that it loads after every other mod's defines. It never
-- overwrites blindly: it looks at the value the active mods ended up with and
-- changes it only when that makes it CHEAPER. If another mod is already cheaper,
-- that mod's value stays.
--
-- No events, no on_actions, no replaced files. Safe to add or remove mid-save.

------------------------------------------------------------------------------
-- CONFIG  (0 = off, 1 = light, 2 = balanced, 3 = maximum)
------------------------------------------------------------------------------
local AI_LEVEL        = 3   -- how often the AI re-thinks economy, research, designs and supply
local COMBAT_AI_LEVEL = 2   -- how often the AI re-thinks battles. Higher makes it fight worse.
local MAP_LEVEL       = 3   -- what the map draws, and from how far away
local LOG_LEVEL       = 3   -- old combat logs and history kept in memory and saves

local AI_DIVISION_CAP = 300    -- most divisions one AI country plans for (vanilla 500). 0 = leave alone.
-- Seconds per game hour. 0 = leave alone. Vanilla: 0.5, 0.2, 0.1, and 0 (uncapped) for speed 5.
local SPEED_2_SECONDS = 0.2    -- the old speed 3
local SPEED_3_SECONDS = 0.07   -- smooth fast gear for heavy mods and late wars
local SPEED_4_SECONDS = 0.03   -- high frame rate gear, good once the war is under way
local SPEED_5_SECONDS = 0.016  -- caps speed 5 so it can draw extra frames. 0 = uncapped as in vanilla.
local SUPPLY_CUTOFF   = 0      -- supply weaker than this counts as none (vanilla 0.1). 0.2 showed no gain, so it is off.
local RESPECT_AI_MODS = true   -- keep values from mods that made the AI sharper than vanilla
local FAST_PEACE      = false  -- true = quicker AI turns in huge peace conferences, simpler AI choices

------------------------------------------------------------------------------
-- HELPERS
-- A missing group, a missing setting or a value of the wrong kind is skipped, so
-- a mod built for an older game version cannot break this file.
------------------------------------------------------------------------------
local function number_in( t, key )
	if type( t ) ~= "table" then return nil end
	local v = t[key]
	if type( v ) ~= "number" then return nil end
	return v
end

local function pick( level, light, balanced, maximum )
	if level == 1 then return light end
	if level == 2 then return balanced end
	if level == 3 then return maximum end
	return nil
end

-- Raise a value to at least X. For "wait this long between checks" settings.
local function at_least( level, group, key, light, balanced, maximum )
	local target, now = pick( level, light, balanced, maximum ), number_in( NDefines[group], key )
	if target ~= nil and now ~= nil and now < target then NDefines[group][key] = target end
end

-- Lower a value to at most X. For "do this many" and "draw this far" settings.
local function at_most( level, group, key, light, balanced, maximum )
	local target, now = pick( level, light, balanced, maximum ), number_in( NDefines[group], key )
	if target ~= nil and now ~= nil and now > target then NDefines[group][key] = target end
end

-- The same two for AI settings, plus the vanilla value. A mod that made the AI
-- sharper than vanilla did it on purpose, so its value is kept.
local function ai_at_least( group, key, vanilla, light, balanced, maximum )
	local now = number_in( NDefines[group], key )
	if RESPECT_AI_MODS and now ~= nil and now < vanilla then return end
	at_least( AI_LEVEL, group, key, light, balanced, maximum )
end

local function ai_at_most( group, key, vanilla, light, balanced, maximum )
	local now = number_in( NDefines[group], key )
	if RESPECT_AI_MODS and now ~= nil and now > vanilla then return end
	at_most( AI_LEVEL, group, key, light, balanced, maximum )
end

local function combat_at_least( group, key, vanilla, light, balanced, maximum )
	local now = number_in( NDefines[group], key )
	if RESPECT_AI_MODS and now ~= nil and now < vanilla then return end
	at_least( COMBAT_AI_LEVEL, group, key, light, balanced, maximum )
end

local function combat_at_most( group, key, vanilla, light, balanced, maximum )
	local now = number_in( NDefines[group], key )
	if RESPECT_AI_MODS and now ~= nil and now > vanilla then return end
	at_most( COMBAT_AI_LEVEL, group, key, light, balanced, maximum )
end

------------------------------------------------------------------------------
-- 1. SIMULATION: scheduled AI and event work
--    Intervals are deliberately uneven (13, 17, 19...) so that the heavy jobs
--    rarely come due on the same day.
------------------------------------------------------------------------------
ai_at_least( "NCountry", "EVENT_PROCESS_OFFSET",                         20,  20,  29,  37 )

ai_at_least( "NAI", "DAYS_BETWEEN_CHECK_BEST_TEMPLATE",              7,  9,   13,  23 )
ai_at_least( "NAI", "DAYS_BETWEEN_CHECK_BEST_EQUIPMENT",             7,  11,  17,  25 )
ai_at_least( "NAI", "DAYS_BETWEEN_CHECK_BEST_DOCTRINE",             30,  31,  43,  61 )
ai_at_least( "NAI", "RESEARCH_DAYS_BETWEEN_WEIGHT_UPDATE",           7,  10,  19,  29 )
ai_at_least( "NAI", "EQUIPMENT_MARKET_UPDATE_FREQUENCY_DAYS",       11,  13,  16,  27 )
ai_at_least( "NAI", "UPGRADE_DIVISION_RELUCTANCE",                   7,  7,   9,   14 )
ai_at_least( "NAI", "REFIT_SHIP_RELUCTANCE",                        28,  28,  41,  59 )

ai_at_least( "NAI", "AI_UPDATE_ROLES_FREQUENCY_HOURS",              48,  59,  83,  127 )
ai_at_least( "NAI", "UPDATE_SUPPLY_MOTORIZATION_FREQUENCY_HOURS",   52,  61,  79,  113 )
ai_at_least( "NAI", "UPDATE_SUPPLY_BOTTLENECKS_FREQUENCY_HOURS",   168,  168, 241, 337 )

-- Combat awareness: kept close to vanilla so the AI still fights properly.
combat_at_least( "NAI", "HOURS_BETWEEN_ENCIRCLEMENT_DISCOVERY",         72,  72,  89,  131 )
combat_at_least( "NAI", "DAYS_BETWEEN_AIR_PRIORITIES_UPDATE",            4,  4,   5,   8 )
combat_at_least( "NAI", "AIFC_UPDATE_FREQUENCY_DAYS",                    5,  5,   7,   11 )
combat_at_least( "NAI", "AIFC_UNIT_NUDGE_FREQUENCY_DAYS",               15,  15,  19,  31 )
combat_at_most(  "NAI", "AIFC_PATH_MAX_COST",                            7,  7.0, 7.0, 6.0 )

-- Naval AI
ai_at_least( "NAI", "AI_NAVAL_GOALS_UPDATE_FREQUENCY_DAYS",          7,  8,   10,  15 )
ai_at_least( "NAI", "AI_CONVOY_COUNT_CACHE_REBUILD_INTERVAL_HOURS",  20,  23,  47,  71 )
ai_at_least( "NAI", "CONVOY_RAIDING_TARGET_RECALC_DAYS",            15,  15,  22,  33 )
ai_at_least( "NAI", "STRIKE_FORCE_TARGET_RECALC_DAYS",               5,  6,   8,   12 )
ai_at_least( "NAI", "AI_OBJECTIVE_DEFAULT_TARGET_RECALC_DAYS",       5,  6,   9,   13 )

-- Raids: Paradox marks the first two of these "PERFORMANCE (HOURLY TICK)".
ai_at_most(  "NRaids", "MAX_STATE_TARGETS_TO_EVALUATE_PER_HOUR",       50,  30,  20,  12 )
ai_at_most(  "NRaids", "MAX_DETECTED_TARGETS_PER_HOUR",                 1,  1,   1,   1 )
ai_at_most(  "NRaids", "MAX_TARGETS_TO_UPDATE_PER_FRAME",             100,  50,  30,  20 )

-- Army size drives almost every other cost: movement, supply, combat, AI, icons.
if AI_DIVISION_CAP > 0 then
	local cap = number_in( NDefines.NAI, "WANTED_UNITS_MAX_WANTED_CAP" )
	if cap ~= nil and cap > AI_DIVISION_CAP and not ( RESPECT_AI_MODS and cap > 500 ) then
		NDefines.NAI.WANTED_UNITS_MAX_WANTED_CAP = AI_DIVISION_CAP
	end
end

-- Other scheduled work
ai_at_least( "NAI", "RAIDS_CREATE_FREQUENCY_DAYS",                  45,  45,  47,  61 )
combat_at_most(  "NAITheatre", "AI_THEATRE_SEARCH_SUPPLY_NODE_MAX_DEPTH",       5,  5,   5,   4 )
combat_at_most(  "NAI", "MAX_MICRO_ATTACKS_PER_ORDER",                   3,  3,   3,   2 )
at_most( AI_LEVEL, "NCountry", "INTERPOLATED_FRONT_STEPS_SHORT",       2, 2, 1 )
-- 0 means "never recalculate on a timer", which is already the cheapest.
if number_in( NDefines.NGame, "TRADE_ROUTE_RECALCULATE_FREQUENCY_DAYS" ) ~= 0 then
	at_least( AI_LEVEL, "NGame", "TRADE_ROUTE_RECALCULATE_FREQUENCY_DAYS", 45, 61, 91 )
end

-- Supply was the largest visible part of the hourly tick in the game's profiler.
-- Cutting off the weakest supply should mean fewer provinces to work through per hub.
-- This one affects gameplay: the outermost fringe of supply range gets nothing.
if SUPPLY_CUTOFF > 0 then
	at_least( 1, "NSupply", "SUPPLY_FLOW_REDUCTION_THRESHOLD", SUPPLY_CUTOFF )
end

-- Paradox marks these two as slow on large conferences.
if FAST_PEACE and type( NDefines.NAI ) == "table" then
	if NDefines.NAI.PEACE_AI_EVALUATE_FOR_NON_ALLIES then NDefines.NAI.PEACE_AI_EVALUATE_FOR_NON_ALLIES = false end
	if NDefines.NAI.PEACE_AI_EVALUATE_OTHER_ALWAYS then NDefines.NAI.PEACE_AI_EVALUATE_OTHER_ALWAYS = false end
end

------------------------------------------------------------------------------
-- 2. PACING: fast speeds that still leave time to draw frames
--    On speed 5 the engine draws one frame per simulated hour, so the frame rate
--    equals game hours per second (measured: 76 hours/s and 77 FPS, vanilla 1936).
--    A capped speed fills the time left in each hour with extra frames.
--    Measured cost of one hour: about 11 ms in vanilla 1936, 39 ms in Millennium Dawn.
------------------------------------------------------------------------------
if type( NDefines.NGame ) == "table" then
	local speeds = NDefines.NGame.GAME_SPEED_SECONDS
	local function faster( gear, seconds )
		local now = number_in( speeds, gear )
		if seconds > 0 and now ~= nil and now > seconds then speeds[gear] = seconds end
	end
	faster( 2, SPEED_2_SECONDS )
	faster( 3, SPEED_3_SECONDS )
	faster( 4, SPEED_4_SECONDS )
	-- Paradox's note says the last entry should be 0 for "unbound", but the engine obeys a
	-- small cap (tested on 1.20.2, vanilla 1937: from 84 ticks/s at 81-85 FPS to 58 ticks/s
	-- at 160-200 FPS). Skipped if speed 4 would end up faster than speed 5.
	local four, five = number_in( speeds, 4 ), number_in( speeds, 5 )
	if SPEED_5_SECONDS > 0 and five == 0 and four ~= nil and four > SPEED_5_SECONDS then
		speeds[5] = SPEED_5_SECONDS
	end
end

------------------------------------------------------------------------------
-- 3. MEMORY AND SAVES: old history is dropped sooner
------------------------------------------------------------------------------
at_most(  LOG_LEVEL, "NGame",       "COMBAT_LOG_MAX_MONTHS",                9,   6,   3 )
at_most(  LOG_LEVEL, "NGame",       "MESSAGE_TIMEOUT_DAYS",                45,  30,  14 )
at_most(  LOG_LEVEL, "NResistance", "GARRISON_LOG_MAX_MONTHS",              9,   6,   3 )
at_most(  LOG_LEVEL, "NNavy",       "NAVAL_COMBAT_RESULT_TIMEOUT_YEARS",    1,   1,   1 )
at_most(  LOG_LEVEL, "NNavy",       "CONVOY_LOSS_HISTORY_TIMEOUT_MONTHS",  12,   6,   3 )
at_most(  LOG_LEVEL, "NNavy",       "NAVAL_ACCIDENTS_DAYS_TO_LIVE",        90,  60,  30 )
at_most(  LOG_LEVEL, "NMilitary",   "GENERATE_AI_DIV_COMMAND_MEDALS",    0.05, 0.02, 0.0 )
if LOG_LEVEL > 0 and type( NDefines.NMilitary ) == "table" and NDefines.NMilitary.GENERATE_AI_DIV_COMMAND_HISTORY_ENTRIES then
	NDefines.NMilitary.GENERATE_AI_DIV_COMMAND_HISTORY_ENTRIES = false
end

------------------------------------------------------------------------------
-- 4. HITCHES: work that lands in a single frame
------------------------------------------------------------------------------
at_most(  MAP_LEVEL, "NGraphics", "MAX_MESHES_LOADED_PER_FRAME",            8,   5,   3 )
at_most(  MAP_LEVEL, "NGraphics", "MAPICON_GROUP_PASSES",                  16,  12,   8 )
-- Provinces that must change hands before a country's whole border is rebuilt.
at_least( MAP_LEVEL, "NGraphics", "GRADIENT_BORDERS_FIELD_COUNTRY_REFRESH", 12, 20,  40 )
at_most(  MAP_LEVEL, "NGraphics", "ROOT_FRONT_MAX_INTERSECTION_TESTS_FRONT", 30, 22, 14 )
at_most(  MAP_LEVEL, "NGraphics", "ROOT_FRONT_MAX_INTERSECTION_TESTS_ORDER", 25, 18, 12 )

-- Seconds between border colour repaints. Every other "frequency" setting in the
-- engine is a waiting time, so higher should be cheaper here too.
at_least( MAP_LEVEL, "NGraphics", "GRADIENT_BORDERS_REFRESH_FREQ",        0.2, 0.3, 0.5 )
-- Vanilla: "smaller value = faster gradient borders".
at_most(  MAP_LEVEL, "NGraphics", "GRADIENT_BORDERS_OPTIMIZATION_RANGE",   30,  30,  24 )

------------------------------------------------------------------------------
-- 5. MAP ICONS: fewer separate stacks, hidden from a closer distance
--    Balanced never lets stacks split further out than vanilla does.
------------------------------------------------------------------------------
at_most(  MAP_LEVEL, "NGraphics", "MAP_ICONS_GROUP_CAM_DISTANCE",         120,  90,  70 )
at_most(  MAP_LEVEL, "NGraphics", "MAP_ICONS_STATE_GROUP_CAM_DISTANCE",   250, 180, 140 )
at_most(  MAP_LEVEL, "NGraphics", "MAP_ICONS_STRATEGIC_GROUP_CAM_DISTANCE", 450, 350, 280 )
at_most(  MAP_LEVEL, "NGraphics", "AIRBASE_ICON_DISTANCE_CUTOFF",         850, 750, 550 )
at_most(  MAP_LEVEL, "NGraphics", "NAVALBASE_ICON_DISTANCE_CUTOFF",       850, 750, 550 )
at_most(  MAP_LEVEL, "NGraphics", "FACILITY_DISTANCE_CUTOFF",             850, 750, 550 )
at_most(  MAP_LEVEL, "NGraphics", "RADAR_ICON_DISTANCE_CUTOFF",          1000, 850, 600 )
at_most(  MAP_LEVEL, "NGraphics", "RESISTANCE_MAP_ICON_DISTANCE_CUTOFF", 1100, 900, 650 )
at_most(  MAP_LEVEL, "NGraphics", "NAVAL_MINES_DISTANCE_CUTOFF",          700, 600, 400 )
at_most(  MAP_LEVEL, "NGraphics", "PROVINCE_NAME_DRAW_DISTANCE",          500, 450, 350 )

-- Different unit types share one icon beyond this height.
at_most(  MAP_LEVEL, "NGraphics", "MAP_ICONS_COARSE_COUNTRY_GROUPING_DISTANCE",           350, 350, 260 )
at_most(  MAP_LEVEL, "NGraphics", "MAP_ICONS_COARSE_COUNTRY_GROUPING_DISTANCE_STRATEGIC", 350, 350, 260 )
at_most(  MAP_LEVEL, "NGraphics", "NAVAL_MISSION_ICONS_DISTANCE_CUTOFF", 1600, 1400, 1100 )
at_most(  MAP_LEVEL, "NGraphics", "ADJACENCY_RULE_DISTANCE_CUTOFF",      1700, 1300, 900 )
at_most(  MAP_LEVEL, "NGraphics", "CRYPTOLOGY_MAP_ICON_DISTANCE_CUTOFF", 1000, 850, 600 )
at_most(  MAP_LEVEL, "NGraphics", "RESOURCE_MAP_ICON_TEXT_CUTOFF",        800, 700, 500 )
at_most(  MAP_LEVEL, "NGraphics", "SUPPLY_ICON_OK_CUTOFF",                750, 650, 450 )
at_most(  MAP_LEVEL, "NGraphics", "SUPPLY_ICON_UNUSED_CUTOFF",            400, 350, 250 )
at_most(  MAP_LEVEL, "NGraphics", "PROVINCE_ANIM_TEXT_DISTANCE_CUTOFF",   500, 400, 250 )

------------------------------------------------------------------------------
-- 6. 3D MODELS AND MAP DETAIL
------------------------------------------------------------------------------
at_most(  MAP_LEVEL, "NGraphics", "DRAW_MAP_OBJECTS_CUTOFF",              900, 700, 450 )
at_most(  MAP_LEVEL, "NGraphics", "MAP_BUILDINGS_SHRINK_DISTANCE",        170, 150, 110 )
at_most(  MAP_LEVEL, "NGraphics", "CITY_SPRAWL_SHRINK_DISTANCE",          200, 180, 130 )
at_most(  MAP_LEVEL, "NGraphics", "TREE_FADE_NEAR",                       230, 190, 140 )
at_most(  MAP_LEVEL, "NGraphics", "TREE_FADE_FAR",                        320, 260, 190 )
at_most(  MAP_LEVEL, "NGraphics", "UNITS_DISTANCE_CUTOFF",                120, 110,  80 )
at_most(  MAP_LEVEL, "NGraphics", "SHIPS_DISTANCE_CUTOFF",                220, 180, 120 )
at_most(  MAP_LEVEL, "NGraphics", "RAILWAY_CAMERA_CUTOFF",                300, 260, 200 )
at_most(  MAP_LEVEL, "NGraphics", "MAX_TRAIN_WAGON_COUNT",                  6,   5,   4 )
at_most(  MAP_LEVEL, "NGraphics", "DRAW_REFRACTIONS_CUTOFF",              230, 200, 120 )
at_most(  MAP_LEVEL, "NGraphics", "DRAW_SHADOWS_CUTOFF",                  350, 250, 150 )
at_most(  MAP_LEVEL, "NGraphics", "WEATHER_DISTANCE_CUTOFF",             1200, 800, 500 )
at_most(  MAP_LEVEL, "NGraphics", "WEATHER_DISTANCE_FADE_LENGTH",         400, 300, 200 )

------------------------------------------------------------------------------
-- 7. ARROWS AND LINES
------------------------------------------------------------------------------
at_most(  MAP_LEVEL, "NGraphics", "UNIT_ARROW_DISTANCE_CUTOFF",           875, 750, 600 )
at_most(  MAP_LEVEL, "NGraphics", "ORDER_MOVE_SMOOTHEN_PASSES",             2,   1,   1 )
at_most(  MAP_LEVEL, "NGraphics", "TRADEROUTE_SMOOTHEN_PASSES",             1,   1,   1 )
at_most(  MAP_LEVEL, "NGraphics", "SUPPLYFLOW_SMOOTHEN_PASSES",             1,   1,   1 )
at_most(  MAP_LEVEL, "NGraphics", "TRADE_ROUTE_MAX_NUM_CONVOYS",            3,   2,   1 )
at_most(  MAP_LEVEL, "NGraphics", "RAID_ARROW_NAVAL_SUBDIVISIONS",         14,  10,   6 )
at_most(  MAP_LEVEL, "NGraphics", "RAID_ARROW_LAND_SUBDIVISIONS",          14,  10,   6 )
at_most(  MAP_LEVEL, "NGraphics", "RAID_ARROW_BALLISTIC_MAX_SEGMENTS",     60,  40,  25 )
at_most(  MAP_LEVEL, "NGraphics", "RAID_ARROW_AIR_MAX_SEGMENTS",           60,  40,  25 )
at_most(  MAP_LEVEL, "NMapMode",  "DEPLOYED_GENERAL_FRONT_LINE_MAX_CAMERA_HEIGHT", 300, 250, 150 )

at_most(  MAP_LEVEL, "NGraphics", "ORDER_FRONT_SMOOTHEN_PASSES",            2,   2,   1 )
at_most(  MAP_LEVEL, "NGraphics", "SNAPPED_OFF_FRONT_SMOOTHEN_PASSES",      2,   1,   1 )
at_most(  MAP_LEVEL, "NGraphics", "DIRECTION_POINTER_DRAW_DISTANCE",     1200, 1000, 700 )
at_least( MAP_LEVEL, "NGraphics", "RAID_ARROW_BALLISTIC_MAX_SEGMENT_LENGTH", 1,  2,   4 )
at_least( MAP_LEVEL, "NGraphics", "RAID_ARROW_AIR_MAX_SEGMENT_LENGTH",       1,  2,   4 )

------------------------------------------------------------------------------
-- 8. AIR WAR VISUALS: fewer 3D planes. Real air combat is untouched.
------------------------------------------------------------------------------
at_least( MAP_LEVEL, "NAirGfx", "FIGHTERS_DIVISION_FACTOR",                45,  90, 180 )
at_least( MAP_LEVEL, "NAirGfx", "BOMBERS_DIVISION_FACTOR",                 45,  90, 180 )
at_least( MAP_LEVEL, "NAirGfx", "TRANSPORT_DIVISION_FACTOR",               45,  90, 180 )
at_least( MAP_LEVEL, "NAirGfx", "SCOUT_PLANE_DIVISION_FACTOR",             45,  90, 180 )
at_least( MAP_LEVEL, "NAirGfx", "MISSILES_DIVISION_FACTOR",                60,  90, 180 )
at_most(  MAP_LEVEL, "NAirGfx", "MAX_DOGFIGHTS_SCENARIOS",                  3,   2,   1 )
at_most(  MAP_LEVEL, "NAirGfx", "MAX_PATROL_SCENARIOS",                     2,   1,   1 )
at_most(  MAP_LEVEL, "NAirGfx", "MAX_BOMBING_SCENARIOS",                    2,   2,   1 )
at_most(  MAP_LEVEL, "NAirGfx", "MAX_MISSILE_BOMBING_SCENARIOS",            2,   2,   1 )
at_most(  MAP_LEVEL, "NAirGfx", "MAX_TRANSPORT_SCENARIOS",                  2,   1,   1 )
at_most(  MAP_LEVEL, "NAirGfx", "MAX_TRAINING_SCENARIOS",                   1,   1,   1 )
at_most(  MAP_LEVEL, "NAirGfx", "MAX_SCOUT_SCENARIOS",                      1,   1,   1 )
-- Vanilla: "LOWER value = more midpoints", so raising it is the cheap direction.
at_least( MAP_LEVEL, "NAirGfx", "AIRPLANES_CURVE_POINT_DENSITY",          3.0, 4.0, 6.0 )
