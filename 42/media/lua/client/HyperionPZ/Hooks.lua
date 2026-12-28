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
        if ok and bound and bound ~= 0 and key == bound then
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

Events.OnGameBoot.Add(function()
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
end)

Events.OnGameStart.Add(function()
    PZ.pendingRestart = {}
    -- restore values if the game was closed while adaptive mode was engaged
    if PZ.adaptiveRestoreInterrupted then PZ.adaptiveRestoreInterrupted() end
    PZ.applySaved()
    -- v1.3.0: reset preemptive state on new game/session
    if PZ.preemptiveState then
        PZ.preemptiveState.active = false
        PZ.preemptiveState.savedBeforePreemptive = nil
    end
end)



Events.OnTick.Add(function()
    if PZ.adaptiveTick then
        local ok, err = pcall(PZ.adaptiveTick)
        if not ok then print("[HyperionPZ] adaptive error: " .. tostring(err)) end
    end
    -- periodic persistence flush (1 s gate): guarantees an eventual write even
    -- when engine saveOptions() keeps resetting its own debounce window
    if PZ.flushDirty then
        local now = os.time()
        if now ~= (PZ._lastFlushCheck or 0) then
            PZ._lastFlushCheck = now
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
        PZ.adaptiveReset()
    end)
end
