-- STRESS: memory stress test for the Apple TV. Balmora in a thunderstorm with 40 different creatures (atronachs etc.),
-- the visuals of every spell effect fired around the player (15 a second, up to 150 left looping), then the same in
-- Vivec so a second town loads on top. Run with god mode (stress-tgm.txt). Progress lines start with STRESS.
local world = require('openmw.world')
local core = require('openmw.core')
local types = require('openmw.types')
local util = require('openmw.util')

local function log(...) print('STRESS', ...) end
local vfx = {}
local start, lastBurst, loops = nil, 0, 0
local done = {}

local function collect()
    local seen = {}
    for _, e in pairs(core.magic.effects.records) do
        for _, f in ipairs({ 'castStatic', 'hitStatic', 'areaStatic', 'boltStatic' }) do
            local okf, sid = pcall(function() return e[f] end)
            if okf and sid and tostring(sid) ~= '' then
                local ok, rec = pcall(function() return types.Static.records[sid] end)
                local particle = e.particle or ''
                if ok and rec and rec.model and not seen[rec.model .. particle] then
                    seen[rec.model .. particle] = true
                    table.insert(vfx, { rec.model, particle })
                end
            end
        end
    end
    log('spell visual variants', #vfx)
end

local function goTo(x, y, name)
    world.players[1]:teleport(world.getExteriorCell(x, y), util.vector3(x * 8192 + 4096, y * 8192 + 4096, 4000), { onGround = true })
    log('teleport', name)
end

local function storm(match)
    local p = world.players[1]
    local region = p.cell and p.cell.region
    if not region or tostring(region) == '' then log('no region for weather') return end
    for _, w in pairs(core.weather.records) do
        if string.find(string.lower(w.name or ''), match) then
            local ok, err = pcall(core.weather.changeWeather, tostring(region), w)
            log('weather', w.name, tostring(region), ok and 'ok' or tostring(err))
            return
        end
    end
end

local function crowd(n)
    local p = world.players[1]
    local placed, seenModel = 0, {}
    for _, rec in pairs(types.Creature.records) do
        if placed >= n then break end
        if rec.model and not seenModel[rec.model] then
            seenModel[rec.model] = true
            local a = placed / n * 2 * math.pi
            local ok = pcall(function()
                world.createObject(rec.id, 1):teleport(p.cell, p.position + util.vector3(math.cos(a) * 700, math.sin(a) * 700, 200), { onGround = true })
            end)
            if ok then placed = placed + 1 end
        end
    end
    log('creatures', placed)
end

local function burst(k)
    if #vfx == 0 then return end
    local p = world.players[1]
    for _ = 1, k do
        local v = vfx[math.random(#vfx)]
        local pos = p.position + util.vector3(math.random(-1500, 1500), math.random(-1500, 1500), math.random(0, 300))
        local opts = { mwMagicVfx = true, particleTextureOverride = v[2], scale = 1 + math.random() }
        if loops < 150 then loops = loops + 1; opts.loop = true; opts.vfxId = 'stress' .. loops end
        pcall(world.vfx.spawn, v[1], pos, opts)
    end
end

local function once(key, t, now, fn) if now >= t and not done[key] then done[key] = true; fn() end end

return { engineHandlers = { onUpdate = function()
    local now = core.getRealTime()
    if not start then start = now; math.randomseed(1) return end
    local t = now - start
    once('collect', 10, t, collect)
    once('balmora', 15, t, function() goTo(-3, -2, 'Balmora') end)
    once('storm1', 35, t, function() storm('thunder') end)
    once('crowd1', 36, t, function() crowd(40) end)
    once('vivec', 200, t, function() goTo(3, -11, 'Vivec') end)
    once('storm2', 220, t, function() storm('ash') end)
    once('crowd2', 221, t, function() crowd(40) end)
    if t >= 37 and t < 330 and now - lastBurst >= 1 then lastBurst = now; burst(15) end
    once('stop', 330, t, function() log('spawning stopped') end)
end } }
