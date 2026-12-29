-- HyperionPZ: entry points (main menu button, hotkey, auto-apply)
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

PZ.keyName = "HyperionPZ"

if keyBinding and Keyboard then
    local exists = false
    for _, b in ipairs(keyBinding) do
        if b.value == PZ.keyName then exists = true break end
    end
    if not exists then
        table.insert(keyBinding, { value = PZ.keyName, key = Keyboard.KEY_F8 })
    end
end

if Events and Events.OnKeyPressed then
    Events.OnKeyPressed.Add(function(key)
        local ok, bound = pcall(function() return getCore():getKey(PZ.keyName) end)
        -- MP: mods load after the key system is initialized, so the named binding
        -- can be unregistered (getKey returns 0) and F8 was silently ignored.
        -- Fall back to the default F8 code; a registered rebinding still wins.
        if not ok or bound == nil or bound == 0 then
            bound = Keyboard and Keyboard.KEY_F8 or 66
        end
        if bound and bound ~= 0 and key == bound then
            local ok2, err = pcall(function() PZ.toggleUI() end)
            if not ok2 then
                print("[HyperionPZ] UI error: " .. tostring(err))
            end
        end
    end)
end

if MainScreen and MainScreen.create then
    local oldCreate = MainScreen.create
    function MainScreen:create()
        oldCreate(self)
        if self.hyperionBtn then return end
        local h = self:getHeight()
        local bh = 32
        local y = h - bh - 20
        -- place below the lowest vanilla button instead of a hardcoded spot
        local ok, children = pcall(function() return self:getChildren() end)
        if ok and children then
            local maxY = 0
            local okIter = pcall(function()
                for i = 0, children:size() - 1 do
                    local c = children:get(i)
                    if c and c.getTitle and c.getHeight and c.getY then
                        local by = c:getY() + c:getHeight()
                        if by > maxY then maxY = by end
                    end
                end
            end)
            if okIter and maxY > 0 then
                y = math.min(maxY + 8, h - bh - 8)
            end
        end
        local btn = ISButton:new(20, y, 240, bh, "HyperionPZ", nil,
            function() PZ.openUI() end)
        btn:initialise()
        btn:instantiate()
        btn:setTitle("HyperionPZ")
        self:addChild(btn)
        self.hyperionBtn = btn
    end
end

-- ========================================================================
-- v1.4.0: Project A-LIFE compatibility
-- ========================================================================
-- Detect the mod once at OnGameBoot. getActivatedMods() returns a Java list;
-- depending on the build its entries are mod-id strings or objects exposing
-- getName()/getId(). Every member is indexed before it is called and every
-- call is pcall-protected (Kahlua2 nil-call guard).
PZ.hasALife = false

function PZ.detectALife()
    PZ.hasALife = false
    if type(getActivatedMods) ~= "function" then return end
    local ok, mods = pcall(getActivatedMods)
    if not ok or mods == nil then return end
    local sizeM = mods.size
    local getM = mods.get
    if sizeM == nil or getM == nil then return end
    local ok2, count = pcall(sizeM, mods)
    if not ok2 or type(count) ~= "number" then return end
    for i = 0, count - 1 do
        local ok3, entry = pcall(getM, mods, i)
        if ok3 and entry ~= nil then
            local name = nil
            if type(entry) == "string" then
                name = entry
            else
                local nm = entry.getName
                if nm ~= nil then
                    local ok4, v = pcall(nm, entry)
                    if ok4 and type(v) == "string" then name = v end
                end
                if name == nil then
                    local idM = entry.getId
                    if idM ~= nil then
                        local ok5, v = pcall(idM, entry)
                        if ok5 and type(v) == "string" then name = v end
                    end
                end
            end
            if name ~= nil then
                local up = string.upper(name)
                if string.find(up, "A%-LIFE") or string.find(up, "ALIFE", 1, true) then
                    PZ.hasALife = true
                    break
                end
            end
        end
    end
    if PZ.hasALife then
        print("[HyperionPZ] Project A-LIFE detected: aggressive entity culling replaced with priority logic culling")
    end
end

-- One-time chat notice. Tries the chat API first, then the overhead halo text,
-- then a clear console line -- never a silent refusal, never a nil call.
local function notifyALife()
    if PZ._aLifeNotified then return end
    PZ._aLifeNotified = true
    local msg = "[HyperionPZ] " .. PZ.t("alifeDetected")
    local sent = false
    if ISChat ~= nil and ISChat.addLineInChat ~= nil then
        local channel = "general"
        if ISChat.instance ~= nil and ISChat.instance.serverChat ~= nil then
            local ch = ISChat.instance.serverChat.channelId
            if ch ~= nil then channel = ch end
        end
        sent = (pcall(ISChat.addLineInChat, msg, channel) == true)
    end
    if not sent and HaloTextHelper ~= nil and HaloTextHelper.addText ~= nil then
        local p = PZ.playerRef and PZ.playerRef() or nil
        if p ~= nil then
            sent = (pcall(HaloTextHelper.addText, p, msg) == true)
        end
    end
    if not sent then print(msg) end
end

Events.OnGameBoot.Add(function()
    if PZ.invalidateAvailability then PZ.invalidateAvailability() end
    PZ.ensureLoaded()
    -- v1.3.0: sync internal performance settings to their runtime state objects
    if PZ.cfg and PZ.cfg.internal then
        for id, v in pairs(PZ.cfg.internal) do
            if id == "entityCulling" then PZ.cullingState.enabled = (v == 1) end
            if id == "cullDistance" then PZ.cullingState.CULL_DISTANCE = tonumber(v) or 40 end
            if id == "uiThrottle" then PZ.uiThrottleEnabled = (v == 1) end
            if id == "preemptiveScaling" then PZ.preemptiveEnabled = (v == 1) end
        end
    end
    PZ.detectALife()
end)

Events.OnGameStart.Add(function()
    if PZ.invalidateAvailability then PZ.invalidateAvailability() end
    PZ.pendingRestart = {}
    -- v1.4.0: cache session objects once (zero-stutter); refreshed at 1 Hz
    if PZ.refreshSessionRefs then PZ.refreshSessionRefs() end
    -- restore values if the game was closed while adaptive mode was engaged
    if PZ.adaptiveRestoreInterrupted then PZ.adaptiveRestoreInterrupted() end
    PZ.applySaved()
    -- v1.3.0: reset preemptive state on new game/session (pool cleared in place)
    if PZ.preemptiveState then
        PZ.preemptiveState.active = false
        local saved = PZ.preemptiveState.savedBeforePreemptive
        if saved ~= nil then for k in pairs(saved) do saved[k] = nil end end
    end
    if PZ.hasALife then notifyALife() end
end)



Events.OnTick.Add(function()
    if PZ.adaptiveTick then
        local ok, err = pcall(PZ.adaptiveTick)
        if not ok then print("[HyperionPZ] adaptive error: " .. tostring(err)) end
    end
    -- periodic persistence flush (1 s gate): guarantees an eventual write even
    -- when engine saveOptions() keeps resetting its own debounce window.
    -- v1.4.0: the same 1 Hz gate refreshes the cached player/cell references
    -- (respawn-safe) so no hot path ever calls getPlayer()/getCell() per frame.
    if PZ.flushDirty then
        local now = os.time()
        if now ~= (PZ._lastFlushCheck or 0) then
            PZ._lastFlushCheck = now
            if PZ.refreshSessionRefs then PZ.refreshSessionRefs() end
            PZ.flushDirty(false)
        end
    end
    -- v1.3.0: experimental entity culling (timer-gated, pcall-protected internally)
    if PZ.entityCullingTick then pcall(PZ.entityCullingTick) end
    -- v1.3.0: preemptive zone/weather scaling (once per second, not every tick)
    if PZ.preemptiveDowngrade then
        local now = os.time()
        if now ~= (PZ._lastPreemptiveGate or 0) then
            PZ._lastPreemptiveGate = now
            pcall(PZ.preemptiveDowngrade)
        end
    end
end)

if Events.OnMainMenuEnter then
    Events.OnMainMenuEnter.Add(function()
        if PZ.flushDirty then PZ.flushDirty(true) end
        if PZ.debugClose then PZ.debugClose() end
        PZ.adaptiveReset()
    end)
end
