# rps_armory

A standalone job armory for **any map**, built on **rps_lib**. It has no MRPD or Prompt dependencies.

- **Storages:** as many as you want. Each is its own **shared job stash** (e.g. Weapons, Equipment) at any coordinates, opened through a target zone or **[E]** 3D text, with a short animation.
- **Quartermaster peds:** one or more. **Collect Loadout** compares `Config.Loadout` with the player's inventory and gives only what's missing, **taken out of the storages** (never created). Weapon serials and metadata are kept, and anything the player can't carry goes back into the storage. You get "Received", "Out of stock" or "You already have all your items" messages.
- **Rank locks:** loadout items with `minGrade`, and storages with `jobs` / `minGrade`.
- **Server checks:** job, rank and distance on every action, plus a loadout cooldown.

Everything goes through **rps_lib**: framework (ESX / QBCore / Qbox), jobs, inventory, stashes, target (ox_target / qb-target / tgiann-target) and notifications. Set the framework, inventory and target in rps_lib's own `config.lua`.

## Requirements

- `rps_lib` **3.4.0 or newer** (stash API)
- Loadouts need an inventory where `rps_lib:HasStashSupport()` is true (ox_inventory, tgiann-inventory). On other inventories the storages still open, but the quartermaster says loadouts aren't available.

```
ensure ox_lib
ensure rps_lib
ensure rps_armory
```

## Setup

1. Stand where a storage or quartermaster should be and run **`/armorypos`**. Paste the printed `coords = vec4(...)` line into `config.lua`. The coordinates shipped in the config are only examples.
2. Set `Config.Jobs` and change `Config.Loadout` to your inventory's item names (on ox: `WEAPON_PISTOL`, `ammo-9`, ...).
3. Stock the storages, since the quartermaster only hands out what's in them.

## Using it next to rps_prompt_exstras

Both can run together. They use separate events and stash IDs (`rps_armory_*` here, `rps_locker_*` there). If you only want this armory, set `Config.Modules.armory = false` in `rps_prompt_exstras/config.lua`.
