local cooldown = {}
local function alive(id, ped)
    if ped == 0 or GetEntityHealth(ped) <= 100 then return false end
    local state = Player(id).state
    for _, key in ipairs(Config.DownedKeys) do
        if state[key] == true then return false end
    end
    return true
end
RegisterNetEvent('hex-bloodpowers:cast', function(target,kind)
    if not Config.Enabled then return end
    local src = source
    if type(target) ~= 'number' or target % 1 ~= 0 or target <= 0 then return end
    if Config.Permission and not IsPlayerAceAllowed(src, Config.Permission) then return end
    local now = GetGameTimer()
    if cooldown[src] and now - cooldown[src] < Config.Cooldown then return end
    local a,b = GetPlayerPed(src),0
    if not alive(src,a) then return end
    if kind == "npc" then
        if not Config.AllowNPCs then return end
        b = NetworkGetEntityFromNetworkId(target)
        if b == 0 or not DoesEntityExist(b) or GetEntityType(b) ~= 1 or GetEntityHealth(b) <= 0 then return end
        for _, id in ipairs(GetPlayers()) do
            if GetPlayerPed(tonumber(id)) == b then return end
        end
        if GetEntityRoutingBucket(b) ~= GetPlayerRoutingBucket(src) then return end
    elseif kind == "player" then
        if target == src or not GetPlayerName(target) then return end
        b = GetPlayerPed(target)
        if not alive(target,b) or GetPlayerRoutingBucket(src) ~= GetPlayerRoutingBucket(target) then return end
    else return end
    if #(GetEntityCoords(a)-GetEntityCoords(b)) > Config.Range then return end
    local owner = kind == 'npc' and NetworkGetEntityOwner(b) or target
    if not owner or owner <= 0 then
        TriggerClientEvent('hex-bloodpowers:notice', src, 'Target has no network owner.')
        return
    end
    cooldown[src] = now
    TriggerClientEvent('hex-bloodpowers:damage', owner, target, kind)
    TriggerClientEvent('hex-bloodpowers:heal', src)
    local bucket = GetPlayerRoutingBucket(src)
    for _, id in ipairs(GetPlayers()) do
        if GetPlayerRoutingBucket(tonumber(id)) == bucket then
            TriggerClientEvent('hex-bloodpowers:visual', tonumber(id), src, target, kind)
        end
    end
end)
AddEventHandler('playerDropped', function() cooldown[source] = nil end)


-- BloodStun: isolated local scope
do
local cooldown = {}
local function alive(id, ped)
    if ped == 0 or GetEntityHealth(ped) <= 100 then return false end
    local state = Player(id).state
    for _, key in ipairs(Config.DownedKeys) do
        if state[key] == true then return false end
    end
    return true
end
RegisterNetEvent('hex-bloodpowers:stunCast', function(x,y,z)
    local src = source
    local C = Config.BloodStun
    if not C.Enabled then return end
    for _,v in ipairs({x,y,z}) do if type(v) ~= 'number' or v ~= v or math.abs(v)>100000 then return end end
    if type(x)~='number' or type(y)~='number' or type(z)~='number' then return end
    if C.Permission and not IsPlayerAceAllowed(src,C.Permission) then return end
    local now = GetGameTimer()
    if cooldown[src] and now-cooldown[src]<C.Cooldown then return end
    local a = GetPlayerPed(src)
    if not alive(src,a) then return end
    local center = vector3(x,y,z)
    local delta = GetEntityCoords(a)-center
    if #delta>C.Range then return end
    if delta.x*delta.x+delta.y*delta.y <= (C.AreaDiameter*0.5)^2 and math.abs(delta.z)<=C.VerticalTolerance then
        TriggerClientEvent('hex-bloodpowers:notice',src,'Cannot target yourself.')
        return
    end
    local bucket = GetPlayerRoutingBucket(src)
    cooldown[src] = now
    for _,id in ipairs(GetPlayers()) do
        id=tonumber(id)
        if GetPlayerRoutingBucket(id)==bucket then TriggerClientEvent('hex-bloodpowers:stunVisual',id,src,x,y,z) end
    end
    SetTimeout(C.ProjectileDuration,function()
        if not GetPlayerName(src) or GetPlayerRoutingBucket(src)~=bucket then return end
        local function inside(ped)
            if ped==0 or not DoesEntityExist(ped) or GetEntityHealth(ped)<=0 or GetEntityRoutingBucket(ped)~=bucket then return false end
            local d=GetEntityCoords(ped)-center
            return d.x*d.x+d.y*d.y <= (C.AreaDiameter*0.5)^2 and math.abs(d.z)<=C.VerticalTolerance
        end
        local players, affected = {}, {}
        for _,id in ipairs(GetPlayers()) do
            id=tonumber(id)
            local ped=GetPlayerPed(id)
            players[ped]=true
            if id~=src and GetPlayerRoutingBucket(id)==bucket and inside(ped) then
                affected[ped] = true
                TriggerClientEvent('hex-bloodpowers:stunApply',id,id,'player',C.Duration)
            end
        end
        if C.AllowNPCs then
            for _,ped in ipairs(GetAllPeds()) do
                if ped ~= a and not players[ped] and not affected[ped] and inside(ped) then
                    affected[ped] = true
                    local owner=NetworkGetEntityOwner(ped)
                    local net=NetworkGetNetworkIdFromEntity(ped)
                    if owner and owner>0 and net and net>0 then TriggerClientEvent('hex-bloodpowers:stunApply',owner,net,'npc',C.Duration) end
                end
            end
        end
    end)
end)

AddEventHandler('playerDropped', function() cooldown[source] = nil end)

end

-- BloodGrip
 do
local C=Config.BloodGrip
local cooldown, locked={},{}
RegisterNetEvent('hex-bloodpowers:gripCast',function(id,kind)
    local src=source
    if not C.Enabled or type(id)~='number' or id%1~=0 or id<=0 or (C.Permission and not IsPlayerAceAllowed(src,C.Permission)) then return end
    local now=GetGameTimer()
    if cooldown[src] and now-cooldown[src]<C.Cooldown then TriggerClientEvent('hex-bloodpowers:notice',src,'BloodGrip is on cooldown.'); return end
    local a=GetPlayerPed(src); if not alive(src,a) then return end
    local b,owner
    if kind=='player' then
        if id==src or not GetPlayerName(id) then return end
        b=GetPlayerPed(id); if not alive(id,b) then return end; owner=id
    elseif kind=='npc' and C.AllowNPCs then
        b=NetworkGetEntityFromNetworkId(id)
        if b==0 or not DoesEntityExist(b) or GetEntityType(b)~=1 or GetEntityHealth(b)<=0 then return end
        for _,v in ipairs(GetPlayers()) do if GetPlayerPed(tonumber(v))==b then return end end
        owner=NetworkGetEntityOwner(b)
    else return end
    local bucket=GetPlayerRoutingBucket(src)
    if not owner or owner<=0 or b==a or GetEntityRoutingBucket(b)~=bucket or GetVehiclePedIsIn(b,false)~=0 then return end
    local dist=#(GetEntityCoords(a)-GetEntityCoords(b)); if dist>C.Range or (locked[b] and locked[b]>now) then return end
    local travel=math.max(500,math.floor(dist/C.PullSpeed*1000))
    cooldown[src]=now; locked[b]=now+travel+C.FreezeDuration
    SetTimeout(travel+C.FreezeDuration,function() if locked[b] and locked[b]<=GetGameTimer() then locked[b]=nil end end)
    TriggerClientEvent('hex-bloodpowers:gripApply',owner,src,id,kind,travel)
    for _,v in ipairs(GetPlayers()) do v=tonumber(v); if GetPlayerRoutingBucket(v)==bucket then TriggerClientEvent('hex-bloodpowers:gripVisual',v,id,kind,travel+C.FreezeDuration) end end
end)
AddEventHandler('playerDropped',function() cooldown[source]=nil end)
end

-- BloodRevive: independent of the existing spells.
do
local C = Config.BloodRevive
local cooldown = {}
local function notice(src,msg) TriggerClientEvent('hex-bloodpowers:notice',src,msg) end
RegisterCommand(C.Command,function(src)
    if src == 0 or not C.Enabled then return end
    if C.Permission and not IsPlayerAceAllowed(src,C.Permission) then return notice(src,'You cannot use BloodRevive.') end
    local ped = GetPlayerPed(src)
    if ped == 0 or not DoesEntityExist(ped) then return end
    local pos=GetEntityCoords(ped)
    local found=false
    for _,cmd in ipairs(GetRegisteredCommands()) do if cmd.name=='revive' then found=true; break end end
    if not found then return notice(src,'BloodRevive: server revive command not found.') end
    local now = GetGameTimer()
    local duration = math.max(0, tonumber(C.Cooldown) or 0)
    if duration > 0 and cooldown[src] and now - cooldown[src] < duration then
        return notice(src, 'BloodRevive is on cooldown.')
    end
    cooldown[src] = now
    ExecuteCommand(('revive %d'):format(src))
    TriggerClientEvent('hex-bloodpowers:reviveHealth',src)
    for _,id in ipairs(GetPlayers()) do
        id=tonumber(id)
        if GetPlayerRoutingBucket(id)==GetPlayerRoutingBucket(src) then
            TriggerClientEvent('hex-bloodpowers:reviveVisual',id,pos.x,pos.y,pos.z)
        end
    end
end,false)
AddEventHandler('playerDropped', function() cooldown[source] = nil end)
print('[hex-bloodpowers] Registered /'..C.Command)
end

-- BloodMark: server-owned schedule, one curse per entity.
do
local C=Config.BloodMark
local marks, cooldown={},{}
local function resolve(id,kind)
    if kind=='player' then return GetPlayerName(id) and GetPlayerPed(id) or 0 end
    return NetworkGetEntityFromNetworkId(id)
end
local function valid(m)
    local p=resolve(m.id,m.kind)
    return p~=0 and p==m.ped and DoesEntityExist(p) and GetEntityHealth(p)>0 and GetEntityRoutingBucket(p)==m.bucket
end
RegisterNetEvent('hex-bloodpowers:markCast',function(id,kind)
    local src=source
    if not C.Enabled or type(id)~='number' or id%1~=0 or id<=0 or (kind~='player' and kind~='npc') then return end
    if C.Permission and not IsPlayerAceAllowed(src,C.Permission) then return end
    local now=GetGameTimer()
    if cooldown[src] and now-cooldown[src]<C.Cooldown then return end
    local a=GetPlayerPed(src); if not alive(src,a) then return end
    if kind=='npc' and not C.AllowNPCs then return end
    local p=resolve(id,kind)
    if p==0 or p==a or not DoesEntityExist(p) or GetEntityType(p)~=1 or GetEntityHealth(p)<=0 then return end
    if kind=='npc' then for _,v in ipairs(GetPlayers()) do if GetPlayerPed(tonumber(v))==p then return end end end
    local bucket=GetPlayerRoutingBucket(src)
    if GetEntityRoutingBucket(p)~=bucket or #(GetEntityCoords(a)-GetEntityCoords(p))>C.Range then return end
    if marks[p] then TriggerClientEvent('hex-bloodpowers:notice',src,'Target is already marked.'); return end
    cooldown[src]=now
    local start=now+math.max(0,C.ProjectileDuration)
    local m={id=id,kind=kind,ped=p,bucket=bucket,start=start,finish=start+math.max(0,C.Duration),nextTick=start+math.max(100,C.TickInterval)}
    marks[p]=m
    for _,v in ipairs(GetPlayers()) do v=tonumber(v); if GetPlayerRoutingBucket(v)==bucket then TriggerClientEvent('hex-bloodpowers:markProjectile',v,src,id,kind) end end
end)
CreateThread(function()
    while true do
        local now=GetGameTimer()
        for p,m in pairs(marks) do
            if not valid(m) then marks[p]=nil
            else
                if now>=m.nextTick and m.nextTick<=m.finish then
                    local owner=m.kind=='player' and m.id or NetworkGetEntityOwner(p)
                    if owner and owner>0 then TriggerClientEvent('hex-bloodpowers:markDamage',owner,m.id,m.kind) end
                    m.nextTick=m.nextTick+math.max(100,C.TickInterval)
                end
                if now>=m.finish and m.nextTick>m.finish then marks[p]=nil end
            end
        end
        Wait(100)
    end
end)
-- Snapshot keeps effects visible to players entering the routing bucket later.
CreateThread(function()
    while true do
        local now=GetGameTimer(); local buckets={}
        for _,m in pairs(marks) do if now>=m.start and now<m.finish and valid(m) then
            buckets[m.bucket]=buckets[m.bucket] or {}; table.insert(buckets[m.bucket],{id=m.id,kind=m.kind,remaining=m.finish-now})
        end end
        for _,v in ipairs(GetPlayers()) do v=tonumber(v); TriggerClientEvent('hex-bloodpowers:markSnapshot',v,buckets[GetPlayerRoutingBucket(v)] or {}) end
        Wait(1000)
    end
end)
AddEventHandler('playerDropped',function() cooldown[source]=nil; for p,m in pairs(marks) do if m.kind=='player' and m.id==source then marks[p]=nil end end end)
end

-- BloodRepel: server-authorized, bucket-scoped active barriers.
do
local C=Config.BloodRepel
local active, cooldown={},{}
RegisterCommand(C.Command,function(src)
    if src==0 or not C.Enabled or (C.Permission and not IsPlayerAceAllowed(src,C.Permission)) then return end
    local ped=GetPlayerPed(src)
    if not alive(src,ped) or GetVehiclePedIsIn(ped,false)~=0 then return end
    local now=GetGameTimer()
    if active[src] or (cooldown[src] and now-cooldown[src]<math.max(0,C.Cooldown)) then return end
    active[src]={ped=ped,bucket=GetPlayerRoutingBucket(src),finish=now+math.max(0,C.Duration)}
    cooldown[src]=now
end,false)
AddEventHandler('playerDropped',function() active[source]=nil; cooldown[source]=nil end)
CreateThread(function()
    local had=false
    while true do
        local now=GetGameTimer(); local buckets={}
        for src,a in pairs(active) do
            if now>=a.finish or not GetPlayerName(src) or GetPlayerPed(src)~=a.ped or not alive(src,a.ped) or GetPlayerRoutingBucket(src)~=a.bucket or GetVehiclePedIsIn(a.ped,false)~=0 then active[src]=nil
            else
                buckets[a.bucket]=buckets[a.bucket] or {}
                table.insert(buckets[a.bucket],{id=src,remaining=a.finish-now})
            end
        end
        local any=next(active)~=nil
        if any or had then
            for _,v in ipairs(GetPlayers()) do v=tonumber(v); TriggerClientEvent('hex-bloodpowers:repelSnapshot',v,buckets[GetPlayerRoutingBucket(v)] or {}) end
        end
        had=any
        Wait(any and 250 or 200)
    end
end)
end
