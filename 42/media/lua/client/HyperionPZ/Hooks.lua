-- HyperionPZ: entry points (main menu button, hotkey, auto-apply)
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

PZ.keyName = "HyperionPZ"

if keyBinding and Keyboard then
    table.insert(keyBinding, { value = PZ.keyName, key = Keyboard.KEY_F8 })
end

Events.OnKeyPressed.Add(function(key)
    local ok, bound = pcall(function() return getCore():getKey(PZ.keyName) end)
    if ok and bound and bound ~= 0 and key == bound then
        PZ.toggleUI()
    end
end)

if MainScreen and MainScreen.create then
    local oldCreate = MainScreen.create
    function MainScreen:create()
        oldCreate(self)
        local btn = ISButton:new(20, self:getHeight() - 92, 240, 32, "HyperionPZ", nil,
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
end)

Events.OnGameStart.Add(function()
    PZ.applySaved()
end)

Events.OnTick.Add(function()
    if PZ.adaptiveTick then PZ.adaptiveTick() end
end)

if Events.OnMainMenuEnter then
    Events.OnMainMenuEnter.Add(function()
        PZ.adaptiveReset()
    end)
end
