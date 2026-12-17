--[[
    rps_armory — job armory for any map.
      - Storages: shared job stashes at any coords (target zone or [E] 3D text)
      - Quartermaster peds: hand out a preset loadout, TAKEN FROM the storages
    Framework, jobs, inventory, stashes, target and notifications: rps_lib.
    Set the framework / inventory / target in rps_lib's own config.lua.

    Coords below are EXAMPLES — stand where you want something and run
    /armorypos, it prints a ready-to-paste vec4 line in F8.
]]

Config = {}

Config.Debug = false

-- Jobs that may use the armory (each storage / quartermaster can override).
Config.Jobs = { 'police', 'lspd', 'bcso', 'sasp' }

-- 'target' = rps_lib target (ox_target / qb-target / tgiann-target, auto-detected)
-- '3dtext' = rps_lib DrawText3D + [E]   (also used automatically when no target runs)
Config.Interaction = 'target'

-- Storage open: animation plays for `delay` ms before the stash opens.
Config.OpenAnimation = {
    enabled = true,
    dict    = 'amb@prop_human_bum_bin@base',
    clip    = 'base',
    delay   = 2500,
}

Config.MaxDistance = 3.0   -- server-side check, storages + quartermasters

-- ─── Storages (each one is its own shared stash) ─────────────────────────────
-- id must be unique (it becomes the stash id rps_armory_<id>). weight in grams.
-- jobs (optional) overrides Config.Jobs, minGrade (optional) restricts by rank.
Config.Storages = {
    {
        id = 'weapons', label = 'Armory - Weapons',
        coords = vec4(452.10, -980.20, 30.69, 90.0),
        size = vec3(1.2, 1.2, 2.0),
        slots = 80, weight = 1000000, minGrade = 0,
    },
    {
        id = 'equipment', label = 'Armory - Equipment',
        coords = vec4(452.10, -982.40, 30.69, 90.0),
        size = vec3(1.2, 1.2, 2.0),
        slots = 80, weight = 1000000, minGrade = 0,
    },
}

-- ─── Quartermasters (loadout peds) ───────────────────────────────────────────
-- coords = where the ped stands (player coords from /armorypos).
Config.Quartermasters = {
    {
        model    = 's_m_y_cop_01',
        coords   = vec4(454.10, -979.90, 30.69, 180.0),
        scenario = 'WORLD_HUMAN_CLIPBOARD',
    },
}

Config.Quartermaster = {
    label         = 'Collect Loadout',
    icon          = 'fas fa-person-military-rifle',
    distance      = 2.0,
    spawnDistance = 40.0,
    cooldown      = 30,     -- seconds between loadout requests per player
    handover      = true,   -- give/take animation
}

-- Storages searched (in order) when filling a loadout — storage ids from above.
Config.LoadoutFrom = { 'weapons', 'equipment' }

-- What every officer should carry. `count` = how many to HAVE; only the
-- difference is given. `minGrade` (optional) limits an entry to ranks.
-- Use YOUR inventory's item names (ox: 'WEAPON_PISTOL', 'ammo-9', ...).
Config.Loadout = {
    { name = 'WEAPON_COMBATPISTOL', count = 1 },
    { name = 'ammo-9',              count = 60 },
    { name = 'WEAPON_STUNGUN',      count = 1 },
    { name = 'WEAPON_NIGHTSTICK',   count = 1 },
    { name = 'WEAPON_FLASHLIGHT',   count = 1 },
    { name = 'handcuffs',           count = 1 },
    { name = 'radio',               count = 1 },
    { name = 'bandage',             count = 5 },
    { name = 'WEAPON_CARBINERIFLE', count = 1,   minGrade = 2 },
    { name = 'ammo-rifle',          count = 120, minGrade = 2 },
}

Config.Text = {
    storageLabel = 'Open %s',
    prompt       = 'Press ~g~E~w~ to open',
    noAccess     = 'You do not have access to the armory.',
    tooFar       = 'You are too far away.',
    failed       = 'Could not open the armory.',
    busy         = 'You are already using the armory.',
    received     = 'Received: %s',
    outOfStock   = 'Out of stock in the armory: %s',
    complete     = 'You already have all your items, I can\'t give you more.',
    cooldown     = 'Come back in %d seconds.',
    unsupported  = 'The quartermaster is unavailable (this inventory does not support armory loadouts).',
}
