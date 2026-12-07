local aiming = false
local function direction(rot)
    local z,x = math.rad(rot.z),math.rad(rot.x)
    return vector3(-math.sin(z)*math.abs(math.cos(x)),math.cos(z)*math.abs(math.cos(x)),math.sin(x))
end
RegisterCommand(Config.Command,function() if not Config.Enabled then return end; aiming = not aiming; if aiming then TriggerEvent('hex-bloodpowers:cancelStunAim'); TriggerEvent('hex-bloodpowers:cancelGripAim'); TriggerEvent('hex-bloodpowers:cancelMarkAim') end end,false)
AddEventHandler('hex-bloodpowers:cancelDrainAim',function() aiming = false end)
local function selectPed(ped, origin, dir)
    local best, bestScore
    for _, other in ipairs(GetGamePool("CPed")) do
        if other ~= ped and (IsPedAPlayer(other) or (Config.AllowNPCs and NetworkGetEntityIsNetworked(other))) and DoesEntityExist(other) and not IsEntityDead(other) and #(GetEntityCoords(ped)-GetEntityCoords(other)) <= Config.Range then
            local chest = GetPedBoneCoords(other,24818,0.0,0.0,0.0)
            local delta = chest-origin
            local depth = delta.x*dir.x+delta.y*dir.y+delta.z*dir.z
            if depth > 0 then
                local miss = #(delta-dir*depth)
                local score = miss/depth
                if miss <= 0.65 and (not bestScore or score < bestScore) and HasEntityClearLosToEntity(ped,other,17) then
                    best,bestScore = other,score
                end
            end
        end
    end
    return best
end
CreateThread(function()
    local ray, hitPed, impact
    while true do
        if not aiming then
            ray,hitPed,impact = nil,nil,nil
            Wait(100)
        else
            Wait(0)
            local ped = PlayerPedId()
            local origin = GetGameplayCamCoord()
            local dir = direction(GetGameplayCamRot(2))
            local dest = origin+dir*(Config.Range+5.0)
            DisableControlAction(0,38,true)
            DisableControlAction(0,177,true)
            if IsEntityDead(ped) or IsDisabledControlJustPressed(0,177) or IsControlJustPressed(0,177) then
                aiming = false
            else
                if ray then
                    local status,hit,coords,normal,entity = GetShapeTestResult(ray)
                    if status ~= 1 then
                        ray,hitPed,impact = nil,nil,nil
                        if status == 2 and (hit == true or hit == 1) then
                            impact = coords
                            if entity ~= 0 and entity ~= ped and DoesEntityExist(entity) and IsEntityAPed(entity) and (IsPedAPlayer(entity) or (Config.AllowNPCs and NetworkGetEntityIsNetworked(entity))) then hitPed = entity end
                        end
                    end
                end
                if not ray then ray = StartShapeTestLosProbe(origin.x,origin.y,origin.z,dest.x,dest.y,dest.z,511,ped,7) end
                local selected = selectPed(ped,origin,dir)
                if hitPed and DoesEntityExist(hitPed) and not IsEntityDead(hitPed) and #(GetEntityCoords(ped)-GetEntityCoords(hitPed)) <= Config.Range and HasEntityClearLosToEntity(ped,hitPed,17) then selected = hitPed end
                local target, kind
                if selected then
                    local idx = NetworkGetPlayerIndexFromPed(selected)
                    if IsPedAPlayer(selected) then
                        if idx ~= -1 then target,kind = GetPlayerServerId(idx), "player" end
                    elseif Config.AllowNPCs and NetworkGetEntityIsNetworked(selected) then
                        target,kind = NetworkGetNetworkIdFromEntity(selected), "npc"
                    end
                end
                local p = target and GetPedBoneCoords(selected,24818,0.0,0.0,0.0) or impact or (origin+dir*5.0)
                local s = Config.OrbDiameter
                DrawMarker(28,p.x,p.y,p.z,0.0,0.0,0.0,0.0,0.0,0.0,s,s,s,255,0,0,255,false,false,2,false,nil,nil,false)
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName(target and 'E: Drain blood | Backspace: Cancel' or 'Aim at a player or NPC | Backspace: Cancel')
                EndTextCommandDisplayHelp(0,false,false,-1)
                if IsDisabledControlJustPressed(0,38) or IsControlJustPressed(0,38) then
                    if target then TriggerServerEvent('hex-bloodpowers:cast',target,kind); aiming = false
                    else TriggerEvent('chat:addMessage',{args={'BloodDrain','No valid target.'}}) end
                end
            end
        end
    end
end)
RegisterNetEvent('hex-bloodpowers:visual',function(caster,victim,kind)
    local ci = GetPlayerFromServerId(caster)
    if ci == -1 then return end
    local a,b = GetPlayerPed(ci),0
    if kind == "npc" then
        if NetworkDoesEntityExistWithNetworkId(victim) then b = NetToPed(victim) end
    else
        local vi = GetPlayerFromServerId(victim)
        if vi ~= -1 then b = GetPlayerPed(vi) end
    end
    if b == 0 or not DoesEntityExist(b) then return end
    RequestNamedPtfxAsset(Config.ParticleAsset)
    local deadline = GetGameTimer()+3000
    while not HasNamedPtfxAssetLoaded(Config.ParticleAsset) do
        if GetGameTimer()>deadline then return end
        Wait(10)
    end
    local start = GetGameTimer()
    while GetGameTimer()-start < Config.Duration and DoesEntityExist(a) and DoesEntityExist(b) do
        local from = GetPedBoneCoords(b,24818,0,0,0)
        local to = GetPedBoneCoords(a,24818,0,0,0)
        local t = ((GetGameTimer()-start)%600)/600
        for i=0,3 do
            local f = (t+i/4)%1
            local p = from+(to-from)*f
            UseParticleFxAssetNextCall(Config.ParticleAsset)
            StartParticleFxNonLoopedAtCoord(Config.Particle,p.x,p.y,p.z,0,0,0,Config.ParticleScale,false,false,false)
        end
        Wait(Config.ParticleInterval)
    end
end)

-- Health changes run on the owning client, independently of particle loading.
RegisterNetEvent('hex-bloodpowers:notice', function(message)
    if source ~= 65535 then return end
    TriggerEvent('chat:addMessage', {args={'BloodDrain', message}})
end)
RegisterNetEvent('hex-bloodpowers:damage', function(target, kind)
    if source ~= 65535 then return end
    local ped = PlayerPedId()
    if kind == 'npc' then
        if not NetworkDoesEntityExistWithNetworkId(target) then return end
        ped = NetToPed(target)
        if ped == 0 or IsPedAPlayer(ped) or not NetworkHasControlOfEntity(ped) then return end
    elseif kind ~= 'player' or target ~= GetPlayerServerId(PlayerId()) then return end
    if not DoesEntityExist(ped) or IsEntityDead(ped) then return end
    local hp = GetEntityHealth(ped)
    SetEntityHealth(ped, math.max(0, hp - Config.Damage))
end)
RegisterNetEvent('hex-bloodpowers:heal', function()
    if source ~= 65535 then return end
    local ped = PlayerPedId()
    local function debugLog(message)
        if Config.DebugHealing then print('[hex-bloodpowers] '..message) end
    end
    local hp = GetEntityHealth(ped)
    if IsEntityDead(ped) or hp <= 100 then debugLog('Healing blocked: dead or critically injured'); return end
    for _, key in ipairs(Config.DownedKeys) do
        if LocalPlayer.state[key] == true then debugLog('Healing blocked by state: '..key); return end
    end
    local nativeMax = GetEntityMaxHealth(ped)
    local cap = Config.MaxHealth
    if hp >= cap then debugLog('Already at configured maximum: '..hp); return end
    if Config.UseConfiguredMaxHealth and nativeMax < cap then
        SetEntityMaxHealth(ped, cap)
    end
    cap = math.min(cap, GetEntityMaxHealth(ped))
    if hp >= cap then debugLog(('Healing blocked: HP %d, native max %d'):format(hp, cap)); return end
    local desired = math.min(cap, hp + Config.Heal)
    SetEntityHealth(ped, desired)
    debugLog(('Heal: before=%d originalMax=%d requested=%d actual=%d'):format(hp,nativeMax,desired,GetEntityHealth(ped)))
    if Config.DebugHealing then
        Wait(500)
        if PlayerPedId() == ped then debugLog('Health after 500ms: '..GetEntityHealth(ped)) end
    end
end)


-- BloodStun: isolated local scope
do
local aiming = false
local nextDrip = 0
local decalsActive = {}
local function direction(rot)
    local z,x = math.rad(rot.z),math.rad(rot.x)
    return vector3(-math.sin(z)*math.abs(math.cos(x)),math.cos(z)*math.abs(math.cos(x)),math.sin(x))
end
RegisterCommand('bloodstun', function()
    if not Config.BloodStun or not Config.BloodStun.Enabled then
        TriggerEvent('chat:addMessage', {args={'BloodStun', 'Disabled or missing configuration.'}})
        return
    end
    aiming = not aiming
    if aiming then TriggerEvent('hex-bloodpowers:cancelDrainAim'); TriggerEvent('hex-bloodpowers:cancelGripAim'); TriggerEvent('hex-bloodpowers:cancelMarkAim') end
    print('[hex-bloodpowers] BloodStun targeting: '..tostring(aiming))
end, false)
print('[hex-bloodpowers] Registered /bloodstun (client v3.0)')
AddEventHandler('hex-bloodpowers:cancelStunAim',function() aiming = false end)
CreateThread(function()
    local ray, hitPed, impact
    while true do
        if not aiming then
            ray,hitPed,impact = nil,nil,nil
            Wait(100)
        else
            Wait(0)
            local ped = PlayerPedId()
            local origin = GetGameplayCamCoord()
            local cfg = Config.BloodStun
            if GetGameTimer() >= nextDrip then
                nextDrip = GetGameTimer() + cfg.PreviewInterval
                RequestNamedPtfxAsset(cfg.ParticleAsset)
                if HasNamedPtfxAssetLoaded(cfg.ParticleAsset) then
                    local hand = GetPedBoneCoords(ped,57005,0.0,0.0,0.0)
                    UseParticleFxAssetNextCall(cfg.ParticleAsset)
                    StartParticleFxNonLoopedAtCoord(cfg.PreviewParticle,hand.x,hand.y,hand.z,0.0,0.0,0.0,cfg.PreviewScale,false,false,false)
                end
            end
            local dir = direction(GetGameplayCamRot(2))
            local dest = origin+dir*(Config.BloodStun.Range+5.0)
            DisableControlAction(0,38,true)
            DisableControlAction(0,177,true)
            if IsEntityDead(ped) or IsDisabledControlJustPressed(0,177) or IsControlJustPressed(0,177) then
                aiming = false
            else
                if ray then
                    local status,hit,coords,normal,entity = GetShapeTestResult(ray)
                    if status ~= 1 then
                        ray,hitPed,impact = nil,nil,nil
                        if status == 2 and (hit == true or hit == 1) then
                            impact = coords
                            if entity ~= 0 and entity ~= ped and DoesEntityExist(entity) and IsEntityAPed(entity) and (IsPedAPlayer(entity) or (Config.BloodStun.AllowNPCs and NetworkGetEntityIsNetworked(entity))) then hitPed = entity end
                        end
                    end
                end
                if not ray then ray = StartShapeTestLosProbe(origin.x,origin.y,origin.z,dest.x,dest.y,dest.z,511,ped,7) end
                local p = impact or (origin+dir*5.0)
                if hitPed and DoesEntityExist(hitPed) then
                    local feet = GetEntityCoords(hitPed)
                    local found, ground = GetGroundZFor_3dCoord(feet.x,feet.y,feet.z+0.5,false)
                    p = vector3(feet.x,feet.y,found and ground or feet.z-0.9)
                end
                local delta = GetEntityCoords(ped)-p
                local selfTarget = delta.x*delta.x+delta.y*delta.y <= (cfg.AreaDiameter*0.5)^2 and math.abs(delta.z)<=cfg.VerticalTolerance
                local valid = impact ~= nil and #delta <= cfg.Range and not selfTarget
                local size = cfg.AreaDiameter
                local alpha = math.floor(255 * cfg.CircleOpacity + 0.5)
                local height = p.z + cfg.CircleHeight
                -- Native horizontal ring, with a soft red dynamic light.
                if impact then
                local r = size * 0.5
                local half = math.min(r * 0.5, math.max(0.005, cfg.CircleThickness * 0.5))
                for j = 0, 95 do
                    local a, b = j * math.pi / 48, (j + 1) * math.pi / 48
                    local ax, ay = math.cos(a), math.sin(a)
                    local bx, by = math.cos(b), math.sin(b)
                    local ix, iy = p.x + ax*(r-half), p.y + ay*(r-half)
                    local ox, oy = p.x + ax*(r+half), p.y + ay*(r+half)
                    local jx, jy = p.x + bx*(r-half), p.y + by*(r-half)
                    local kx, ky = p.x + bx*(r+half), p.y + by*(r+half)
                    DrawPoly(ix,iy,height,ox,oy,height,kx,ky,height,255,0,0,alpha)
                    DrawPoly(ix,iy,height,kx,ky,height,jx,jy,height,255,0,0,alpha)
                end
                if cfg.CircleGlow > 0 then
                    DrawLightWithRange(p.x,p.y,height+0.15,255,0,0,size*0.5,cfg.CircleGlow)
                end
                end
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName(selfTarget and 'Cannot target yourself | Backspace: Cancel' or (valid and 'E: Blood stun | Backspace: Cancel' or 'Aim at a surface in range | Backspace: Cancel'))
                EndTextCommandDisplayHelp(0,false,false,-1)
                if IsDisabledControlJustPressed(0,38) or IsControlJustPressed(0,38) then
                    if valid then TriggerServerEvent('hex-bloodpowers:stunCast',p.x,p.y,p.z); aiming = false
                    else TriggerEvent('chat:addMessage',{args={'BloodStun',selfTarget and 'Cannot target yourself.' or 'No valid impact point.'}}) end
                end
            end
        end
    end
end)

local C = Config.BloodStun
local active = {}
local function resolve(id, kind)
    if kind == 'npc' then return NetworkDoesEntityExistWithNetworkId(id) and NetToPed(id) or 0 end
    local idx = GetPlayerFromServerId(id)
    return idx ~= -1 and GetPlayerPed(idx) or 0
end
local function release(ped, entry)
    if DoesEntityExist(ped) then FreezeEntityPosition(ped, entry.wasFrozen) end
    active[ped] = nil
end
RegisterNetEvent('hex-bloodpowers:stunApply',function(id,kind,duration)
    if source ~= 65535 then return end
    local ped = resolve(id,kind)
    if ped == 0 or not DoesEntityExist(ped) then return end
    if kind == 'player' and ped ~= PlayerPedId() then return end
    if kind == 'npc' and (IsPedAPlayer(ped) or not NetworkHasControlOfEntity(ped)) then return end
    if not active[ped] then active[ped] = {wasFrozen = type(IsEntityPositionFrozen) == "function" and IsEntityPositionFrozen(ped) or false, kind = kind} end
    active[ped].untilTime = GetGameTimer()+duration
    FreezeEntityPosition(ped,true)
    if kind == 'npc' then ClearPedTasksImmediately(ped) end
end)
CreateThread(function()
    while true do
        if not next(active) then Wait(100) else
            Wait(0)
            for ped,entry in pairs(active) do
                if not DoesEntityExist(ped) or IsEntityDead(ped) or GetGameTimer() >= entry.untilTime or (entry.kind == 'player' and ped ~= PlayerPedId()) then release(ped,entry)
                else
                    FreezeEntityPosition(ped,true)
                    if entry.kind == 'player' then
                        DisablePlayerFiring(PlayerId(),true)
                        for _,control in ipairs({21,22,23,24,25,30,31,32,33,34,35,36,37,44,45,69,70,71,72,75,92,114,140,141,142,143,257,263,264,331}) do DisableControlAction(0,control,true) end
                    else
                        if NetworkHasControlOfEntity(ped) then ClearPedTasks(ped) end
                    end
                end
            end
        end
    end
end)
RegisterNetEvent('hex-bloodpowers:stunVisual',function(caster,x,y,z)
    if source ~= 65535 then return end
    local a = resolve(caster,'player')
    local p = vector3(x,y,z)
    RequestNamedPtfxAsset(C.ParticleAsset)
    local start = GetGameTimer()
    while GetGameTimer()-start < C.ProjectileDuration do
        if a ~= 0 and DoesEntityExist(a) and HasNamedPtfxAssetLoaded(C.ParticleAsset) then
            local f = (GetGameTimer()-start)/C.ProjectileDuration
            local from = GetPedBoneCoords(a,57005,0,0,0)
            local pos = from+(p-from)*f
            UseParticleFxAssetNextCall(C.ParticleAsset)
            StartParticleFxNonLoopedAtCoord(C.Particle,pos.x,pos.y,pos.z,0,0,0,C.ParticleScale,false,false,false)
        end
        Wait(35)
    end
    if HasNamedPtfxAssetLoaded(C.ParticleAsset) then
        for i=1,3 do
            UseParticleFxAssetNextCall(C.ParticleAsset)
            StartParticleFxNonLoopedAtCoord(C.ImpactParticle,p.x,p.y,p.z+0.3,0.0,0.0,i*120.0,C.ImpactScale,false,false,false)
        end
    end
    local found,ground = GetGroundZFor_3dCoord(p.x,p.y,p.z+0.5,false)
    z = found and ground or p.z
    local decals = {}
    for i=1,C.PoolCount do
        local angle = i*6.283/C.PoolCount
        local x,y = p.x+math.cos(angle)*C.PoolSize*0.22,p.y+math.sin(angle)*C.PoolSize*0.22
        local decal = AddDecal(1010,x,y,z+0.03,0.0,0.0,-1.0,0.0,1.0,0.0,C.PoolSize,C.PoolSize,0.55,0.0,0.0,1.0,-1.0,false,false,false)
        if decal and decal ~= 0 then decals[#decals+1] = decal; decalsActive[decal] = true end
    end
    Wait(C.Duration)
    for _,decal in ipairs(decals) do RemoveDecal(decal); decalsActive[decal] = nil end
end)
AddEventHandler('onResourceStop',function(name)
    if name ~= GetCurrentResourceName() then return end
    for ped,entry in pairs(active) do release(ped,entry) end
    for decal in pairs(decalsActive) do RemoveDecal(decal) end
end)

end

-- BloodGrip
 do
local C = Config.BloodGrip
local aiming, selected = false, nil
local function resolve(id, kind)
    if kind == 'npc' then return NetworkDoesEntityExistWithNetworkId(id) and NetToPed(id) or 0 end
    local idx = GetPlayerFromServerId(id)
    return idx ~= -1 and GetPlayerPed(idx) or 0
end
local function eligible(p, me)
    return p ~= me and DoesEntityExist(p) and not IsEntityDead(p) and not IsPedInAnyVehicle(p,false) and (IsPedAPlayer(p) or (C.AllowNPCs and NetworkGetEntityIsNetworked(p))) and #(GetEntityCoords(p)-GetEntityCoords(me)) <= C.Range and HasEntityClearLosToEntity(me,p,17)
end
RegisterCommand(C.Command,function()
    if not C.Enabled then return end
    aiming = not aiming; selected = nil
    if aiming then TriggerEvent('hex-bloodpowers:cancelDrainAim'); TriggerEvent('hex-bloodpowers:cancelStunAim'); TriggerEvent('hex-bloodpowers:cancelMarkAim') end
end,false)
AddEventHandler('hex-bloodpowers:cancelGripAim',function() aiming=false end)
print('[hex-bloodpowers] Registered /'..C.Command)
CreateThread(function()
    local candidates, refresh = {}, 0
    while true do
        if not aiming then refresh=0; Wait(100) else
            Wait(0)
            local me=PlayerPedId()
            for _,k in ipairs({38,177,174,175}) do DisableControlAction(0,k,true) end
            if IsEntityDead(me) or IsDisabledControlJustPressed(0,177) then aiming=false else
                if GetGameTimer()>=refresh then
                    refresh=GetGameTimer()+200; candidates={}
                    for _,p in ipairs(GetGamePool('CPed')) do if eligible(p,me) then candidates[#candidates+1]=p end end
                    local pos=GetEntityCoords(me)
                    table.sort(candidates,function(a,b) local da,db=#(GetEntityCoords(a)-pos),#(GetEntityCoords(b)-pos); if da==db then return a<b end; return da<db end)
                end
                local idx=1
                for i,p in ipairs(candidates) do if p==selected then idx=i; break end end
                if #candidates>0 then
                    if IsDisabledControlJustPressed(0,174) then idx=(idx-2)%#candidates+1 end
                    if IsDisabledControlJustPressed(0,175) then idx=idx%#candidates+1 end
                    selected=candidates[idx]
                else selected=nil end
                local valid=selected and eligible(selected,me)
                if valid then
                    local p=GetPedBoneCoords(selected,24818,0.0,0.0,0.0); local s=C.OrbDiameter
                    DrawMarker(28,p.x,p.y,p.z,0.0,0.0,0.0,0.0,0.0,0.0,s,s,s,255,0,0,200,false,false,2,false,nil,nil,false)
                end
                BeginTextCommandDisplayHelp('STRING'); AddTextComponentSubstringPlayerName(valid and ('Left/Right: Target '..idx..'/'..#candidates..' | E: Grip | Backspace: Cancel') or 'No eligible target | Backspace: Cancel'); EndTextCommandDisplayHelp(0,false,false,-1)
                if valid and IsDisabledControlJustPressed(0,38) then
                    if IsPedAPlayer(selected) then local i=NetworkGetPlayerIndexFromPed(selected); if i~=-1 then TriggerServerEvent('hex-bloodpowers:gripCast',GetPlayerServerId(i),'player') end
                    else TriggerServerEvent('hex-bloodpowers:gripCast',NetworkGetNetworkIdFromEntity(selected),'npc') end
                    aiming=false
                end
            end
        end
    end
end)
local active={}
local function release(p,e)
    if DoesEntityExist(p) then FreezeEntityPosition(p,e.wasFrozen); SetEntityVelocity(p,0.0,0.0,0.0) end
    active[p]=nil
end
RegisterNetEvent('hex-bloodpowers:gripApply',function(caster,id,kind,travel)
    if source~=65535 then return end
    local p=resolve(id,kind)
    if p==0 or active[p] or (kind=='player' and p~=PlayerPedId()) or (kind=='npc' and (IsPedAPlayer(p) or not NetworkHasControlOfEntity(p))) then return end
    local a=resolve(caster,'player'); if a==0 then return end
    local start=GetEntityCoords(p)
    local dest=GetOffsetFromEntityInWorldCoords(a,0.0,C.StopDistance,0.0)
    local found,z=GetGroundZFor_3dCoord(dest.x,dest.y,dest.z+1.0,false)
    if found then dest=vector3(dest.x,dest.y,z+0.9) end
    active[p]={start=start,dest=dest,began=GetGameTimer(),travel=travel,wasFrozen=type(IsEntityPositionFrozen)=='function' and IsEntityPositionFrozen(p) or false,kind=kind,caster=caster}
    if kind=='npc' then ClearPedTasksImmediately(p) end
    FreezeEntityPosition(p,true)
end)
CreateThread(function()
    while true do
        if not next(active) then Wait(100) else Wait(0)
            for p,e in pairs(active) do
                local elapsed=GetGameTimer()-e.began
                if not DoesEntityExist(p) or IsEntityDead(p) or elapsed>=e.travel+C.FreezeDuration or (e.kind=='player' and p~=PlayerPedId()) or resolve(e.caster,'player')==0 then release(p,e)
                else
                    FreezeEntityPosition(p,true)
                    if elapsed<e.travel then
                        local t=math.min(1.0,elapsed/e.travel); local pos=e.start+(e.dest-e.start)*t
                        SetEntityCoordsNoOffset(p,pos.x,pos.y,pos.z,false,false,false)
                    elseif not e.arrived then SetEntityCoordsNoOffset(p,e.dest.x,e.dest.y,e.dest.z,false,false,false); e.arrived=true end
                    if e.kind=='player' then
                        DisablePlayerFiring(PlayerId(),true)
                        for _,k in ipairs({21,22,23,24,25,30,31,32,33,34,35,36,37,44,45,75,140,141,142,143,257,263,264,331}) do DisableControlAction(0,k,true) end
                    elseif NetworkHasControlOfEntity(p) then ClearPedTasks(p) end
                end
            end
        end
    end
end)
RegisterNetEvent('hex-bloodpowers:gripVisual',function(id,kind,duration)
    if source~=65535 then return end
    CreateThread(function()
        local finish=GetGameTimer()+duration
        RequestNamedPtfxAsset(C.ParticleAsset)
        while not HasNamedPtfxAssetLoaded(C.ParticleAsset) and GetGameTimer()<finish do Wait(20) end
        while GetGameTimer()<finish do
            local p=resolve(id,kind)
            if p~=0 and DoesEntityExist(p) and not IsEntityDead(p) then
                local v=GetPedBoneCoords(p,24818,0.0,0.0,0.0)
                UseParticleFxAssetNextCall(C.ParticleAsset)
                StartParticleFxNonLoopedAtCoord(C.Particle,v.x,v.y,v.z,0.0,0.0,0.0,C.ParticleScale,false,false,false)
            end
            Wait(C.ParticleInterval)
        end
    end)
end)
AddEventHandler('onResourceStop',function(name) if name==GetCurrentResourceName() then for p,e in pairs(active) do release(p,e) end end end)
end

-- BloodRevive: admin command handles resurrection.
do
local C=Config.BloodRevive
RegisterNetEvent('hex-bloodpowers:reviveHealth',function()
    if source~=65535 then return end
    TriggerEvent('hex-bloodpowers:cancelDrainAim')
    TriggerEvent('hex-bloodpowers:cancelStunAim')
    TriggerEvent('hex-bloodpowers:cancelGripAim'); TriggerEvent('hex-bloodpowers:cancelMarkAim')
    CreateThread(function()
        Wait(C.HealthDelay)
        local ped=PlayerPedId()
        if IsEntityDead(ped) or IsPedDeadOrDying(ped,true) then
            TriggerEvent('hex-bloodpowers:notice','BloodRevive: admin revive did not restore native life.')
            return
        end
        if Config.UseConfiguredMaxHealth and GetEntityMaxHealth(ped)<Config.MaxHealth then SetEntityMaxHealth(ped,Config.MaxHealth) end
        SetEntityHealth(ped,math.min(GetEntityMaxHealth(ped),100+C.Health))
    end)
end)
RegisterNetEvent('hex-bloodpowers:reviveVisual',function(x,y,z)
    if source~=65535 then return end
    CreateThread(function()
        RequestNamedPtfxAsset(C.ParticleAsset)
        local deadline=GetGameTimer()+3000
        while not HasNamedPtfxAssetLoaded(C.ParticleAsset) do if GetGameTimer()>deadline then return end Wait(20) end
        local finish=GetGameTimer()+C.EffectDuration
        repeat
            for i=1,4 do
                local angle=i*math.pi/2+GetGameTimer()/500
                UseParticleFxAssetNextCall(C.ParticleAsset)
                StartParticleFxNonLoopedAtCoord(C.Smoke,x+math.cos(angle)*0.7,y+math.sin(angle)*0.7,z-0.4,0.0,0.0,0.0,C.SmokeScale,false,false,false)
                UseParticleFxAssetNextCall(C.ParticleAsset)
                StartParticleFxNonLoopedAtCoord(C.Blood,x+math.cos(angle)*0.5,y+math.sin(angle)*0.5,z+0.3,0.0,0.0,0.0,C.BloodScale,false,false,false)
            end
            Wait(500)
        until GetGameTimer()>=finish
    end)
end)
end

-- BloodMark
 do
local C=Config.BloodMark
local aiming,selected=false,nil
local function resolve(id,kind)
    if kind=='npc' then return NetworkDoesEntityExistWithNetworkId(id) and NetToPed(id) or 0 end
    local i=GetPlayerFromServerId(id); return i~=-1 and GetPlayerPed(i) or 0
end
local function eligible(p,me)
    return p~=me and DoesEntityExist(p) and not IsEntityDead(p) and (IsPedAPlayer(p) or (C.AllowNPCs and NetworkGetEntityIsNetworked(p))) and #(GetEntityCoords(p)-GetEntityCoords(me))<=C.Range and HasEntityClearLosToEntity(me,p,17)
end
local function particle(name,pos,scale)
    if not HasNamedPtfxAssetLoaded(C.ParticleAsset) then RequestNamedPtfxAsset(C.ParticleAsset); return end
    UseParticleFxAssetNextCall(C.ParticleAsset)
    StartParticleFxNonLoopedAtCoord(name,pos.x,pos.y,pos.z,0.0,0.0,0.0,scale,false,false,false)
end
RegisterCommand(C.Command,function()
    if not C.Enabled then return end
    aiming=not aiming; selected=nil
    if aiming then TriggerEvent('hex-bloodpowers:cancelDrainAim'); TriggerEvent('hex-bloodpowers:cancelStunAim'); TriggerEvent('hex-bloodpowers:cancelGripAim') end
end,false)
AddEventHandler('hex-bloodpowers:cancelMarkAim',function() aiming=false end)
CreateThread(function()
    local candidates,refresh,fx={},0,0
    while true do
        if not aiming then refresh=0; Wait(100) else
            Wait(0)
            local me=PlayerPedId(); local now=GetGameTimer()
            for _,k in ipairs({38,177,174,175}) do DisableControlAction(0,k,true) end
            if IsEntityDead(me) or IsDisabledControlJustPressed(0,177) then aiming=false else
                if now>=fx then fx=now+math.max(50,C.PreviewInterval); particle(C.PreviewParticle,GetPedBoneCoords(me,57005,0,0,0),C.PreviewScale) end
                if now>=refresh then
                    refresh=now+200; candidates={}
                    for _,p in ipairs(GetGamePool('CPed')) do if eligible(p,me) then candidates[#candidates+1]=p end end
                    local pos=GetEntityCoords(me)
                    table.sort(candidates,function(a,b) local da,db=#(GetEntityCoords(a)-pos),#(GetEntityCoords(b)-pos); if da==db then return a<b end; return da<db end)
                end
                local idx=1
                for i,p in ipairs(candidates) do if p==selected then idx=i; break end end
                if #candidates>0 then
                    if IsDisabledControlJustPressed(0,174) then idx=(idx-2)%#candidates+1 end
                    if IsDisabledControlJustPressed(0,175) then idx=idx%#candidates+1 end
                    selected=candidates[idx]
                else selected=nil end
                local ok=selected and eligible(selected,me)
                if ok then local p=GetPedBoneCoords(selected,24818,0,0,0); local s=C.OrbDiameter; DrawMarker(28,p.x,p.y,p.z,0.0,0.0,0.0,0.0,0.0,0.0,s,s,s,255,0,0,200,false,false,2,false,nil,nil,false) end
                BeginTextCommandDisplayHelp('STRING'); AddTextComponentSubstringPlayerName(ok and ('Left/Right: Target '..idx..'/'..#candidates..' | E: Mark | Backspace: Cancel') or 'No eligible target | Backspace: Cancel'); EndTextCommandDisplayHelp(0,false,false,-1)
                if ok and IsDisabledControlJustPressed(0,38) then
                    if IsPedAPlayer(selected) then local i=NetworkGetPlayerIndexFromPed(selected); if i~=-1 then TriggerServerEvent('hex-bloodpowers:markCast',GetPlayerServerId(i),'player') end
                    else TriggerServerEvent('hex-bloodpowers:markCast',NetworkGetNetworkIdFromEntity(selected),'npc') end
                    aiming=false
                end
            end
        end
    end
end)
RegisterNetEvent('hex-bloodpowers:markProjectile',function(caster,id,kind)
    if source~=65535 then return end
    local start=GetGameTimer(); local duration=math.max(1,C.ProjectileDuration)
    repeat
        local a,b=resolve(caster,'player'),resolve(id,kind)
        if a~=0 and b~=0 then local from=GetPedBoneCoords(a,57005,0,0,0); local to=GetPedBoneCoords(b,24818,0,0,0); particle(C.ProjectileParticle,from+(to-from)*math.min(1,(GetGameTimer()-start)/duration),C.ProjectileScale) end
        Wait(35)
    until GetGameTimer()-start>=duration
end)
RegisterNetEvent('hex-bloodpowers:markDamage',function(id,kind)
    if source~=65535 then return end
    local p=resolve(id,kind)
    if p==0 or IsEntityDead(p) or (kind=='player' and p~=PlayerPedId()) or (kind=='npc' and (IsPedAPlayer(p) or not NetworkHasControlOfEntity(p))) then return end
    SetEntityHealth(p,math.max(0,GetEntityHealth(p)-math.max(0,math.floor(C.Damage))))
end)
local bleeding={}
local pools={}
local function removePool(i)
    RemoveDecal(pools[i].handle)
    table.remove(pools,i)
end
local function bloodPool(p)
    local v=GetEntityCoords(p)
    local found,z=GetGroundZFor_3dCoord(v.x,v.y,v.z+0.5,false)
    if not found or math.abs(v.z-z)>2.0 or IsPedInAnyVehicle(p,false) or IsEntityInWater(p) then return end
    local cap=math.max(0,math.floor(C.MaxPools))
    if cap==0 then return end
    while #pools>=cap do removePool(1) end
    local h=AddDecal(1010,v.x,v.y,z+0.03,0.0,0.0,-1.0,0.0,1.0,0.0,C.PoolSize,C.PoolSize,0.55,0.0,0.0,1.0,-1.0,false,false,false)
    if h and h~=0 then pools[#pools+1]={handle=h,finish=GetGameTimer()+C.PoolLifetime} end
end
AddEventHandler('onResourceStop',function(name)
    if name==GetCurrentResourceName() then for i=#pools,1,-1 do removePool(i) end end
end)
RegisterNetEvent('hex-bloodpowers:markSnapshot',function(entries)
    if source~=65535 then return end
    local seen={}
    for _,m in ipairs(entries) do
        local k=m.kind..':'..m.id; seen[k]=true
        bleeding[k]={id=m.id,kind=m.kind,finish=GetGameTimer()+m.remaining}
    end
    for k in pairs(bleeding) do if not seen[k] then bleeding[k]=nil end end
end)
CreateThread(function()
    while true do
        for k,e in pairs(bleeding) do
            if GetGameTimer()>=e.finish then bleeding[k]=nil else
                local p=resolve(e.id,e.kind)
                if p~=0 and DoesEntityExist(p) and not IsEntityDead(p) then
                    particle(C.BleedParticle,GetPedBoneCoords(p,C.BleedBone,0.0,0.0,0.0),C.BleedScale)
                    bloodPool(p)
                end
            end
        end
        for i=#pools,1,-1 do if GetGameTimer()>=pools[i].finish then removePool(i) end end
        Wait(next(bleeding) and math.max(50,C.BleedInterval) or 500)
    end
end)
end

-- BloodRepel: each client moves only its own ped and NPCs it controls.
do
local C=Config.BloodRepel
local barriers={}
RegisterNetEvent('hex-bloodpowers:repelSnapshot',function(entries)
    if source~=65535 then return end
    local fresh={}; local now=GetGameTimer()
    for _,a in ipairs(entries) do fresh[a.id]={finish=now+a.remaining} end
    barriers=fresh
end)
-- Local-only radius indicator; render every frame while the server snapshot is active.
CreateThread(function()
    while true do
        local active=barriers[GetPlayerServerId(PlayerId())]
        local ped=PlayerPedId()
        if C.ShowRadius and active and GetGameTimer()<active.finish and not IsEntityDead(ped) and not IsPedInAnyVehicle(ped,false) then
            local pos=GetEntityCoords(ped)
            local found,z=GetGroundZFor_3dCoord(pos.x,pos.y,pos.z+0.5,false)
            local height=(found and math.abs(pos.z-z)<3.0) and z or (pos.z-GetEntityHeightAboveGround(ped))
            -- Narrow native polygon ribbon, centered on the actual radius.
            local segments=96
            local r=C.Radius
            local half=math.min(r*0.5,math.max(0.005,C.RadiusThickness*0.5))
            local h=height+C.RadiusHeight
            local inner,outer=r-half,r+half
            for i=0,segments-1 do
                local a,b=i*2.0*math.pi/segments,(i+1)*2.0*math.pi/segments
                local ix,iy=pos.x+math.cos(a)*inner,pos.y+math.sin(a)*inner
                local ox,oy=pos.x+math.cos(a)*outer,pos.y+math.sin(a)*outer
                local jx,jy=pos.x+math.cos(b)*inner,pos.y+math.sin(b)*inner
                local px,py=pos.x+math.cos(b)*outer,pos.y+math.sin(b)*outer
                DrawPoly(ix,iy,h,ox,oy,h,px,py,h,255,0,0,C.RadiusAlpha)
                DrawPoly(ix,iy,h,px,py,h,jx,jy,h,255,0,0,C.RadiusAlpha)
            end
            Wait(0)
        else
            Wait(50)
        end
    end
end)
local function casterPed(id)
    local i=GetPlayerFromServerId(id)
    if i==-1 then return 0 end
    return GetPlayerPed(i)
end
-- Ground decals age independently of the caster and use native timed fading.
local visuals={}
local groundDecals={}
local groundFades={}
local function clearVisual(id)
    visuals[id]=nil
end
AddEventHandler('onResourceStop',function(name)
    if name==GetCurrentResourceName() then
        for _,d in ipairs(groundDecals) do RemoveDecal(d.handle) end
    end
end)
local function drawBloodGround(e,p,pos)
    local now=GetGameTimer()
    local lifetime=math.max(1000,C.GroundLifetime)
    e.center=pos
    e.groundUntil=now+lifetime
    local r=math.max(0.1,C.Radius)
    local rings=math.max(1,math.min(5,math.floor(C.GroundRings)))
    local size=r/rings*2.0
    local fade=math.min(lifetime-100,math.max(0,C.GroundFadeIn))
    local steps=fade>0 and math.max(2,math.min(8,math.floor(C.GroundFadeSteps))) or 1
    local opacity=1.0-(1.0-math.max(0.0,math.min(1.0,C.GroundOpacity)))^(1.0/steps)
    local function pool(x,y)
        local found,z=GetGroundZFor_3dCoord(x,y,pos.z+0.5,false)
        if not found or math.abs(pos.z-z)>2.0 then return end
        if #groundFades>=C.GroundMaxDecals then return end
        groundFades[#groundFades+1]={x=x,y=y,z=z+0.03,size=size,opacity=opacity,
            start=now,finish=now+lifetime,fade=fade,steps=steps,step=0}
    end
    pool(pos.x,pos.y)
    for ring=1,rings do
        local distance=(r-size*0.5)*ring/rings
        local count=math.max(6,math.ceil(2*math.pi*distance/(size*0.72)))
        for i=0,count-1 do
            local a=i*2*math.pi/count
            pool(pos.x+math.cos(a)*distance,pos.y+math.sin(a)*distance)
        end
    end
end
CreateThread(function()
    while true do
        local now=GetGameTimer()
        local me=PlayerPedId()
        local wanted={}
        for id,a in pairs(barriers) do
            local p=casterPed(id)
            if now<a.finish and p~=0 and DoesEntityExist(p) and not IsEntityDead(p) and not IsPedInAnyVehicle(p,false) and #(GetEntityCoords(me)-GetEntityCoords(p))<100.0 then
                wanted[id]=p
            end
        end
        for id,e in pairs(visuals) do
            if wanted[id]~=e.ped then clearVisual(id) end
        end
        for id,p in pairs(wanted) do
            local e=visuals[id]
            if not e then e={ped=p,nextBleed=0,nextGround=0}; visuals[id]=e end
            if now>=e.nextBleed then
                e.nextBleed=now+math.max(50,C.BleedInterval)
                if not HasNamedPtfxAssetLoaded(C.ParticleAsset) then RequestNamedPtfxAsset(C.ParticleAsset) else
                    local pos=GetPedBoneCoords(p,C.BleedBone,0.0,0.0,0.0)
                    UseParticleFxAssetNextCall(C.ParticleAsset)
                    StartParticleFxNonLoopedAtCoord(C.BleedParticle,pos.x,pos.y,pos.z,0.0,0.0,0.0,C.BleedScale,false,false,false)
                end
            end
            if now>=e.nextGround then
                e.nextGround=now+math.max(100,C.GroundRefresh)
                local pos=GetEntityCoords(p)
                if IsEntityInWater(p) or GetEntityHeightAboveGround(p)>2.0 then e.center=nil
                elseif not e.center or #(pos-e.center)>=C.GroundMoveThreshold or now>=e.groundUntil then drawBloodGround(e,p,pos) end
            end
        end
        -- Native decals have no live alpha setter. Layer low-opacity decals over time.
        for i=#groundFades,1,-1 do
            local d=groundFades[i]
            if now>=d.finish then table.remove(groundFades,i) else
                local due=d.fade==0 and d.steps or math.min(d.steps,math.floor((now-d.start)/d.fade*(d.steps-1))+1)
                while d.step<due and #groundDecals<C.GroundMaxDecals do
                    d.step=d.step+1
                    local h=AddDecal(1010,d.x,d.y,d.z,0.0,0.0,-1.0,0.0,1.0,0.0,d.size,d.size,0.55,0.0,0.0,d.opacity,(d.finish-now)/1000.0,false,false,false)
                    if h and h~=0 then groundDecals[#groundDecals+1]={handle=h,finish=d.finish+1000} end
                end
                if d.step>=d.steps then table.remove(groundFades,i) end
            end
        end
        for i=#groundDecals,1,-1 do
            if now>=groundDecals[i].finish then RemoveDecal(groundDecals[i].handle); table.remove(groundDecals,i) end
        end
        Wait((next(barriers) or #groundFades>0) and 50 or 200)
    end
end)
local function push(p,center,caster)
    if p==caster or IsEntityDead(p) or IsPedInAnyVehicle(p,false) or IsEntityInWater(p) then return end
    local pos=GetEntityCoords(p); local dx,dy=pos.x-center.x,pos.y-center.y
    local dist=math.sqrt(dx*dx+dy*dy)
    if dist>=C.Radius or math.abs(pos.z-center.z)>C.VerticalTolerance then return end
    if not HasEntityClearLosToEntity(caster,p,17) then return end
    if dist<0.01 then local f=GetEntityForwardVector(caster); dx,dy=f.x,f.y; dist=math.max(0.01,math.sqrt(dx*dx+dy*dy)) end
    local vx,vy=dx/dist,dy/dist
    local vel=GetEntityVelocity(p)
    local speed=math.max(0,C.PushSpeed)
    if vel.x*vx+vel.y*vy<speed then SetEntityVelocity(p,vx*speed,vy*speed,vel.z) end
end
CreateThread(function()
    local npcs={}; local refresh=0
    while true do
        if not next(barriers) then npcs={}; refresh=0; Wait(200) else
            local now=GetGameTimer(); local me=PlayerPedId()
            if C.AllowNPCs and now>=refresh then
                refresh=now+250; npcs={}
                for _,p in ipairs(GetGamePool('CPed')) do
                    if not IsPedAPlayer(p) and (not NetworkGetEntityIsNetworked(p) or NetworkHasControlOfEntity(p)) then npcs[#npcs+1]=p end
                end
            end
            for id,a in pairs(barriers) do
                if now>=a.finish then barriers[id]=nil else
                    local caster=casterPed(id)
                    if caster~=0 and DoesEntityExist(caster) and not IsEntityDead(caster) then
                        local center=GetEntityCoords(caster)
                        if #(GetEntityCoords(me)-center)<100.0 then
                            push(me,center,caster)
                            for _,p in ipairs(npcs) do if DoesEntityExist(p) and (not NetworkGetEntityIsNetworked(p) or NetworkHasControlOfEntity(p)) then push(p,center,caster) end end

                        end
                    end
                end
            end
            Wait(25)
        end
    end
end)
end
