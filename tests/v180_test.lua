-- v1.8.0: horde virtualization port + ini keys + availability gating.
local H = dofile("tests/harness.lua")
local check, PZ = H.check, H.PZ

local savedGetCell, savedGetPlayer = getCell, getPlayer
local savedVZM, savedAddV, savedIsClient = VirtualZombieManager, addVirtualZombie, isClient

local zombies = {}
local pool, virtualAdded = 0, 0
local function mkZombie(x, y, opts)
    opts = opts or {}
    return {
        getX = function() return x end,
        getY = function() return y end,
        getZ = function() return opts.z or 0 end,
        isSceneCulled = function() return opts.culled ~= false end,
        getTarget = function() return opts.target end,
        getThumpTarget = function() return opts.thump end,
        isOnFloor = function() return opts.floor == true end,
        getEatBodyTarget = function() return opts.eat end,
    }
end
local list = {}
function list:size() return #zombies end
function list:get(i) return zombies[i + 1] end
local vzm = {}
vzm.removeZombieFromWorld = function(_, z)
    for i = 1, #zombies do
        if zombies[i] == z then table.remove(zombies, i) return true end
    end
    return false
end
vzm.addToReusable = function(_, z) pool = pool + 1 end
vzm.reusableZombiesSize = function() return pool end
VirtualZombieManager = { instance = vzm }
addVirtualZombie = function(x, y) virtualAdded = virtualAdded + 1 end
isClient = function() return false end
getCell = function() return { getZombieList = function() return list end } end
getPlayer = function() return {
    getX = function() return 0 end,
    getY = function() return 0 end,
    getZ = function() return 0 end,
} end
PZ._player, PZ._cell = nil, nil

for i = 1, 700 do zombies[#zombies + 1] = mkZombie(100 + i % 50, 100 + i % 37) end
local nearZ = mkZombie(5, 5)
local targetZ = mkZombie(200, 200, { target = {} })
local floorZ = mkZombie(210, 210, { floor = true })
local visibleZ = mkZombie(220, 220, { culled = false })
zombies[#zombies + 1] = nearZ
zombies[#zombies + 1] = targetZ
zombies[#zombies + 1] = floorZ
zombies[#zombies + 1] = visibleZ

PZ.probeVirtualize()
check(PZ.cullingState._apiOk == true, "virtualization API probe OK with mock")
check(PZ.available(PZ.settingsById.entityCulling) == true, "entityCulling available when API present")
PZ:setInternal("entityCulling", 1)
PZ:setInternal("cullDistance", 30)
check(PZ.cullingState.CULL_DISTANCE == 60, "cullDistance clamped to safe floor 60")

local function contains(z)
    for i = 1, #zombies do if zombies[i] == z then return true end end
    return false
end
local function run(n) for i = 1, n do PZ.entityCullingTick() end end

run(600)
check(PZ.cullingState.culled >= 9, "virtualization processes batches after start delay")
check(virtualAdded == PZ.cullingState.culled, "one addVirtualZombie per successful cycle")
check(pool == PZ.cullingState.culled, "reusable pool grows 1:1")
check(contains(nearZ) and contains(targetZ) and contains(floorZ) and contains(visibleZ),
    "near/target/floor/visible zombies never virtualized")

PZ.hasALife = true
local before = PZ.cullingState.culled
run(300)
check(PZ.cullingState.culled == before, "A-LIFE blocks virtualization by default")
PZ.cfg.alifeAllowVirtualize = 1
run(300)
check(PZ.cullingState.culled > before, "alifeAllowVirtualize=1 override works")
PZ.hasALife = false
PZ.cfg.alifeAllowVirtualize = 0

isClient = function() return true end
before = PZ.cullingState.culled
run(300)
check(PZ.cullingState.culled == before, "MP client blocks virtualization")
isClient = function() return false end

PZ.cfg.virtualizeAbove = 700
PZ.cfg.virtualizeFloor = 560
PZ.cfg.adaptiveFpsTrigger = 0
PZ.cfg.internal.cullDistance = 40
PZ._cfgDirty = true
PZ.saveConfig(true)
PZ.cfg = nil
PZ.ensureLoaded()
check(PZ.cfg.virtualizeAbove == 700 and PZ.cfg.virtualizeFloor == 560, "virtualize ini roundtrip")
check(PZ.cfg.adaptiveFpsTrigger == 0, "adaptiveFpsTrigger ini roundtrip")
check(PZ.cfg.internal.cullDistance == 60, "legacy cullDistance=40 clamped on load")

VirtualZombieManager = nil
PZ.probeVirtualize()
check(PZ.available(PZ.settingsById.entityCulling) == false, "row unavailable when API missing")
VirtualZombieManager = { instance = vzm }
PZ.probeVirtualize()

local realRemove = vzm.removeZombieFromWorld
vzm.removeZombieFromWorld = function(self, z)
    realRemove(self, z)
    if #zombies > 0 then table.remove(zombies, 1) end
    return true
end
PZ.virtualizeReset()
PZ.cfg.virtualizeAbove = 650
run(400)
check(PZ.cullingState._disabled == true, "structural delta failure disables feature for safety")
vzm.removeZombieFromWorld = realRemove

check(H.caught == 0, "no nil-call exceptions across virtualization paths")

getCell, getPlayer = savedGetCell, savedGetPlayer
VirtualZombieManager, addVirtualZombie, isClient = savedVZM, savedAddV, savedIsClient
PZ._player, PZ._cell = nil, nil
H.finish()
