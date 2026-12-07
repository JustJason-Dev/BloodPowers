-- All Cooldown values are milliseconds; 0 disables the spell cooldown.
-- Enabled = false disables the corresponding spell. Restart resource after editing.
Config = { Enabled = true, Command = 'blooddrain', Damage = 200, Heal = 200, MaxHealth = 5000, Range = 25.0, OrbDiameter = 0.3, Duration = 2000, Cooldown = 5000, ParticleAsset = 'core', Particle = 'blood_mist', ParticleScale = 0.65, ParticleInterval = 100, Permission = false }
-- Set Permission to an ACE string to restrict casting.
-- Add your medical resource's downed-state keys here if different.
Config.DownedKeys = {'isDead', 'isdead', 'dead', 'inLaststand', 'laststand'}

Config.AllowNPCs = true -- Networked NPC peds only.

Config.UseConfiguredMaxHealth = true -- Raise native ped maximum to configured maximum when healing.
Config.DebugHealing = false -- Enable F8 healing diagnostics.

Config.BloodStun = { Enabled = true, Command = 'bloodstun', Range = 35.0, AreaDiameter = 3.2, VerticalTolerance = 1.5, Duration = 7000, Cooldown = 5000, AllowNPCs = true, Permission = false, ParticleAsset = 'core', Particle = 'blood_mist', ParticleScale = 0.8, ProjectileDuration = 450, PoolSize = 2.0, PoolCount = 3 }

Config.BloodStun.PreviewParticle = "blood_fall"
Config.BloodStun.PreviewScale = 0.275
Config.BloodStun.PreviewInterval = 120
Config.BloodStun.ImpactParticle = "blood_mist"
Config.BloodStun.ImpactScale = 2.0

Config.BloodStun.CircleOpacity = 0.25 -- 0.0 invisible, 1.0 opaque
Config.BloodStun.CircleThickness = 0.12 -- outline width in meters
Config.BloodStun.CircleHeight = 0.06 -- meters above target surface
Config.BloodStun.CircleGlow = 0.6 -- native light intensity

Config.BloodGrip = { Enabled = true, Command = 'bloodgrip', Range = 25.0, Cooldown = 5000, FreezeDuration = 5000, PullSpeed = 3.0, StopDistance = 1.0, AllowNPCs = true, Permission = false, OrbDiameter = 0.4, ParticleAsset = 'core', Particle = 'blood_mist', ParticleScale = 0.65, ParticleInterval = 120 }

Config.BloodRevive = {
    Enabled = true, Command = 'bloodrevive', Permission = false,
    Cooldown = 0, -- milliseconds; 0 disables cooldown
    Health = 100, -- playable HP above GTA's 100 base
    HealthDelay = 2000, -- milliseconds to allow admin revive to finish
    ParticleAsset = 'core', Smoke = 'exp_grd_bzgas_smoke', Blood = 'blood_mist',
    SmokeScale = 3.0, BloodScale = 2.5, EffectDuration = 3000
}

Config.BloodMark = { Enabled = true, Command = 'bloodmark', Permission = false,
    Range = 25.0, AllowNPCs = true, Cooldown = 5000,
    Damage = 20, TickInterval = 10000, Duration = 600000,
    ParticleAsset = 'core', PreviewParticle = 'blood_fall', PreviewScale = 0.275,
    PreviewInterval = 120, ProjectileParticle = 'blood_mist', ProjectileScale = 0.65,
    ProjectileDuration = 450, BleedParticle = 'blood_mist', BleedScale = 0.9, BleedInterval = 1200, BleedBone = 24818,
    PoolSize = 0.8, PoolLifetime = 20000, MaxPools = 100, OrbDiameter = 0.4 }

Config.BloodRepel = {
    Enabled = true, Command = 'bloodrepel', Permission = false,
    Radius = 4.0, ShowRadius = true, RadiusAlpha = 33, RadiusThickness = 0.04, RadiusHeight = 0.10, Duration = 20000, Cooldown = 5000,
    PushSpeed = 4.0, VerticalTolerance = 1.5, AllowNPCs = true,
    ParticleAsset = 'core', BleedParticle = 'blood_fall', BleedScale = 0.5,
    BleedInterval = 150, BleedBone = 24818,
    GroundRings = 3, GroundOpacity = 0.85, GroundRefresh = 250, GroundMoveThreshold = 0.5, GroundLifetime = 5000,
    GroundFadeIn = 1000, GroundFadeSteps = 5, GroundMaxDecals = 600
}
