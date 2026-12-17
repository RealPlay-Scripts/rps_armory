# Changelog

All notable changes to **rps_armory** are documented here.

## [1.0.1] - 2026-12-14

### Added
- **Update check.** On start the server console tells you when a newer version is out (`rps_version.lua`, compares the fxmanifest `version`). It stays quiet when the check service can't be reached. Delete the file to turn it off.

## [1.0.0]

Release the changelog starts from. What it does:

- Job armory for any map, split out of rps_prompt_exstras (needs rps_lib 3.4.0+ for the stash API).
- Unlimited storages, each a shared job stash (`rps_armory_<id>`), opened by target or [E] with an optional animation.
- Quartermaster peds with "Collect Loadout": gives only the missing items from `Config.Loadout`, taken out of the storages (`Config.LoadoutFrom` order) with serials and metadata kept. Anything you can't carry goes back.
- Rank locks per loadout entry (`minGrade`) and per storage (`jobs` / `minGrade`).
- Job, rank and distance checked on the server for every action, plus a loadout cooldown.
- `/armorypos` prints a vec4 to paste into the config.
- Loadouts need ox_inventory or tgiann-inventory. Runs side by side with rps_prompt_exstras (own events and stash ids).
