std = "lua51"
globals = {
    "HyperionPZ", "getCore", "getPerformance", "getTextOrNull", "getText",
    "getModStorage", "getSoundManager", "Events", "keyBinding", "Keyboard",
    "MainScreen", "ISButton", "ISPanel", "UIFont", "getTextManager",
    "getMouseX", "getMouseY", "getCell", "getClimateManager", "getPlayer",
    "getActivatedMods", "getTimestamp", "ISChat", "HaloTextHelper",
    "IG_UI_RU", "IG_UI_EN", "HyperionTest",
    "VirtualZombieManager", "addVirtualZombie", "isClient",
}
unused_args = false
unused = false
redefined = false
shadow = false
max_line_length = false
-- 512: single-iteration pairs() loops are the intentional Kahlua2-safe
-- non-empty check idiom (base next may be nil in Build 42).
ignore = { "512", "611", "612", "613", "614", "631" }
