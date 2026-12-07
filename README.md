# Hex-BloodPowers

**Developed by JustJason Designs**

**Version:** 1.0.0  
**Framework:** Standalone  
**Platform:** FiveM  
**Required:** OneSync

## Overview

Hex-BloodPowers is a standalone supernatural ability package designed for FiveM roleplay servers. Featuring six unique blood magic abilities, the resource combines offensive, defensive, restorative and crowd-control mechanics with native GTA V particles, lighting and blood effects.

Each ability is independently configurable, allowing server owners to customize damage, healing, cooldowns, durations, targeting ranges and visual effects to suit their server's gameplay and supernatural lore.

The resource has been extensively tested and refined for its official release.

## Features

- Six unique blood magic abilities.
- Standalone functionality.
- Player and networked NPC targeting.
- Synchronized multiplayer effects.
- Native GTA V particles and blood decals.
- Individually configurable cooldowns.
- Individual ability enable/disable settings.
- Customizable damage, healing, range and duration.
- Customizable particle sizes and visual intensity.
- Server-side casting validation.
- Optional ACE permissions.
- Routing bucket compatibility.
- Automatic effect cleanup.
- No custom asset requirements.
- No specific ambulance job dependencies.

## Installation

1. Place the `hex-bloodpowers` folder inside your server's resources directory.
2. Ensure OneSync is enabled.
3. Add the following lines to your `server.cfg`:

```cfg
add_ace resource.hex-bloodpowers command.revive allow
ensure hex-bloodpowers
```

4. Customize the available settings in `config.lua`.
5. Restart your server or start the resource.

The ACE permission above is required for BloodRevive to execute the server's existing admin revival command. Players do not require administrator permissions to use this ability.

## Commands

| Command | Ability | Default Cooldown |
|---|---|---|
| `/blooddrain` | Blood Drain | 5 seconds |
| `/bloodstun` | Blood Stun | 5 seconds |
| `/bloodgrip` | Blood Grip | 5 seconds |
| `/bloodrevive` | Blood Revive | None |
| `/bloodmark` | Blood Mark | 5 seconds |
| `/bloodrepel` | Blood Repel | 5 seconds |

## Abilities

### Blood Drain

`/blooddrain`

Drain the life force from a targeted character and absorb it as personal health.

- Deals 200 damage to the target.
- Restores 200 health to the caster.
- 25-meter casting range.
- Supports players and networked NPCs.
- Red targeting sphere.
- Native blood particle effects.
- Healing respects the configured maximum health.
- Does not revive incapacitated casters.

### Blood Stun

`/bloodstun`

Cast a concentrated burst of blood magic at a selected location, temporarily immobilizing characters caught within its area of effect.

- 35-meter casting range.
- 3.2-meter effect diameter.
- 7-second stun duration.
- Prevents affected characters from moving or engaging in combat.
- Affects eligible players and networked NPCs.
- Does not inflict damage.
- Caster is excluded from the effect.
- Blood drips from the caster's hand during targeting.
- Native blood projectile, impact burst and temporary blood decals.
- Red targeting circle with 25% opacity and a 0.12-meter outline.

### Blood Grip

`/bloodgrip`

Manipulate a targeted character's body, forcibly drawing them toward the caster and temporarily immobilizing them.

- 25-meter targeting range.
- 3-meter-per-second pull speed.
- Target stops approximately 1 meter in front of the caster.
- Immobilizes the target for 5 seconds after arrival.
- Supports players and networked NPCs.
- Continuous native blood mist during the effect.
- Does not inflict damage.
- Excludes characters inside vehicles.

### Blood Revive

`/bloodrevive`

Harness blood magic to restore life to the caster.

- Revives the caster using the server's existing admin revival command.
- Restores 100 playable health following revival.
- Large native blood and smoke effects.
- No default cooldown.
- No health-based casting restrictions.
- No specific ambulance job integration.
- Does not allow the caster to revive other characters.

BloodRevive requires an existing server-side `revive` command that accepts a player server ID and supports execution from a server resource.

Required ACE permission:

```cfg
add_ace resource.hex-bloodpowers command.revive allow
```

### Blood Mark

`/bloodmark`

Inflict a persistent blood curse upon a targeted character, causing gradual health loss and continuous bleeding.

- Deals 20 damage every 10 seconds.
- Curse lasts for 10 minutes.
- Up to 1,200 total damage over the full duration.
- 25-meter targeting range.
- Supports players and networked NPCs.
- Blood drips from the caster's hand during targeting.
- Blood projectile travels toward the selected target.
- Marked characters periodically spurt blood.
- Blood pools remain on the ground as the target moves.
- Multiple characters can be marked simultaneously.
- Marks do not stack on the same character.
- Marks expire upon target death, removal or routing bucket change.

### Blood Repel

`/bloodrepel`

Create a moving supernatural barrier that continuously repels nearby characters, preventing them from approaching the caster.

- 4-meter radius.
- 8-meter total diameter.
- 20-second duration.
- Smoothly pushes nearby characters outward.
- Continuously repels characters attempting to enter the protected area.
- Supports players and networked NPCs.
- Does not intentionally inflict damage.
- Harmless bleeding effect surrounds the caster.
- Blood gradually appears across the ground within the spell radius.
- Ground blood persists for approximately 5 seconds before fading.
- Subtle red radius indicator visible only to the caster.
- Radius indicator follows the caster and disappears when the spell expires.
- Active barriers cannot stack on the same caster.

## Targeting Controls

| Control | Action |
|---|---|
| E | Confirm target and cast |
| Left Arrow | Select previous character |
| Right Arrow | Select next character |
| Backspace | Cancel targeting |

Blood Drain uses aim-based character targeting.

Blood Stun uses location-based targeting.

Blood Grip and Blood Mark use character selection.

Blood Revive and Blood Repel activate immediately without requiring a target.

## Configuration

All primary resource settings are located in `config.lua`.

Server owners can independently customize each ability, including:

- Command availability.
- Command names.
- Cooldowns.
- Damage amounts.
- Healing amounts.
- Maximum health.
- Casting ranges.
- Effect radii and diameters.
- Ability durations.
- Damage intervals.
- NPC targeting.
- Movement and repulsion speeds.
- Particle types and sizes.
- Particle emission frequency.
- Blood decal size and persistence.
- Ground circle opacity, thickness and height.
- Optional ACE permission restrictions.

### Enable or Disable Abilities

Every ability can be independently enabled or disabled.

| Ability | Configuration |
|---|---|
| Blood Drain | `Config.Enabled` |
| Blood Stun | `Config.BloodStun.Enabled` |
| Blood Grip | `Config.BloodGrip.Enabled` |
| Blood Revive | `Config.BloodRevive.Enabled` |
| Blood Mark | `Config.BloodMark.Enabled` |
| Blood Repel | `Config.BloodRepel.Enabled` |

Set the corresponding value to `true` to enable an ability or `false` to disable it.

Disabled abilities cannot be cast and are enforced server-side.

### Cooldowns and Durations

All cooldowns and time-based configuration values are measured in milliseconds unless otherwise specified.

| Time | Configuration Value |
|---|---:|
| Disabled cooldown | 0 |
| 1 second | 1000 |
| 5 seconds | 5000 |
| 10 seconds | 10000 |
| 20 seconds | 20000 |
| 30 seconds | 30000 |
| 1 minute | 60000 |
| 5 minutes | 300000 |
| 10 minutes | 600000 |
| 1 hour | 3600000 |
| 2 hours | 7200000 |

Set an ability's cooldown to `0` to remove its cooldown entirely.

Cooldowns are independent, enforced server-side and reset upon player disconnection or resource restart.

Restart the resource after modifying configuration settings.

## Multiplayer Synchronization

Hex-BloodPowers supports synchronized spell effects and interactions between players and networked NPCs.

The resource utilizes server-side validation, network entity ownership and routing bucket checks to manage targeting, damage, healing, movement effects and active abilities.

Native particles and blood decals are rendered on clients using synchronized spell information. Targeting previews and personal radius indicators remain local to the caster.

## Compatibility

Hex-BloodPowers is designed to operate independently of specific roleplay frameworks.

- Standalone.
- OneSync required.
- No external particle assets.
- No mandatory inventory integration.
- No specific ambulance job dependency.
- Configurable maximum health, defaulting to 5,000.
- Optional ACE-based ability restrictions.

BloodRevive utilizes the server's existing administrative revival command, allowing it to operate without directly integrating a particular medical resource.

## Credits

**JustJason Designs**

Designed and developed for immersive supernatural roleplay, providing configurable blood magic mechanics for vampires, blood witches and other supernatural characters.

---

**Hex-BloodPowers | Version 1.0.0**

*Harness the power within.*
