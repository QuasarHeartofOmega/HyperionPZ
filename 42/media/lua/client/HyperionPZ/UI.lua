-- HyperionPZ: settings window.
-- Left column: presets / toggles (custom-drawn). Right: scrollable settings list
-- implemented as a child panel with setScrollHeight + stencil, built only after
-- PZ.ensureLoaded() has filled PZ.settingsById.
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

local LEFT_W = 250
local LIST_X = LEFT_W + 16
local LIST_Y = 96
local BOTTOM_H = 104
local ROW_H = 26
local HEADER_H = 30

local C_TEXT = { r = 0.92, g = 0.93, b = 0.95 }
local C_DIM = { r = 0.55, g = 0.58, b = 0.62 }
local C_ACCENT = { r = 0.25, g = 0.62, b = 0.95 }
local C_GREEN = { r = 0.35, g = 0.80, b = 0.45 }
local C_ORANGE = { r = 0.95, g = 0.68, b = 0.25 }

local PRESET_COLORS = {
    ultraperf = { r = 0.20, g = 0.65, b = 0.35 },
    perf = { r = 0.35, g = 0.65, b = 0.30 },
    balance = { r = 0.25, g = 0.55, b = 0.85 },
    quality = { r = 0.65, g = 0.45, b = 0.85 },
    ultraquality = { r = 0.85, g = 0.35, b = 0.55 },
}

-- ========================================================================
-- v1.3.0: UI RENDER THROTTLE (Solution 2)
-- ========================================================================
-- When enabled, heavy per-frame computations (tooltip text building, wrapText,
-- full settings-row redraw) are skipped if:
--   * the mouse has NOT moved in the last 0.1 seconds (using a frame counter
--     since os.clock()/os.time() may have too coarse resolution), AND
--   * the cursor is NOT hovering over an interactive region.
-- The result is cached from the previous "real" render and reused.
PZ.uiThrottleEnabled = true

local _throttleState = {
    lastMouseX = -999,
    lastMouseY = -999,
    framesSinceMove = 0,
    THROTTLE_FRAMES = 6,   -- ~6 frames at 60fps ~ 0.1s
    isThrottled = false,
    cachedMX = 0,
    cachedMY = 0,
    cachedRegions = nil,
    cachedHoverTip = nil,
}

-- Returns true if we should skip expensive UI computation this frame
local function shouldThrottle(mx, my)
    if not PZ.uiThrottleEnabled then return false end
    local ts = _throttleState
    -- Detect mouse movement
    if mx ~= ts.lastMouseX or my ~= ts.lastMouseY then
        ts.lastMouseX = mx
        ts.lastMouseY = my
        ts.framesSinceMove = 0
        ts.isThrottled = false
        return false
    end
    ts.framesSinceMove = ts.framesSinceMove + 1
    if ts.framesSinceMove < ts.THROTTLE_FRAMES then
        ts.isThrottled = false
        return false
    end
    -- Mouse is stationary, check if it's over an interactive region
    -- (If over a region, we still need to update hover state)
    ts.isThrottled = true
    return true
end

-- Kahlua-safe call: never pass a nil function to pcall(). On Build 42's Kahlua2
-- BaseLib.pcall(nil, ...) raises "Object tried to call nil in pcall" before it
-- can protect anything, and KahluaThread dumps a full stack trace. Because
-- UI:render/List:render run every frame, one nil here floods console.txt and
-- aborts the rest of the render -- which is what killed the preset buttons.
local function callOr(fn, ...)
    if fn == nil then return nil end
    local ok, v = pcall(fn, ...)
    if ok then return v end
    return nil
end

-- Core.lua's coreObj() is a FILE-LOCAL helper: every PZ Lua file is a separate
-- chunk, so locals from Core.lua are NOT visible here. Calling coreObj() from
-- UI.lua (commit 45448c4) was a nil-global call that aborted PZ.openUI() on F8
-- ("attempt to call global 'coreObj' (a nil value)"). Resolve the Java Core
-- object locally, Kahlua-safe: index/type-check first, never pcall a nil.
local function coreObj()
    if type(getCore) ~= "function" then return nil end
    local ok, core = pcall(getCore)
    if ok and core ~= nil then return core end
    return nil
end

-- Non-empty table test without the base `next`: Build 42's Kahlua2 can expose
-- `next` as nil, and calling a nil global is exactly the
-- "Object tried to call nil" error that aborted UI:render on the
-- current-preset line (the window then kept only the close + preset regions).
-- pairs() is used throughout this mod and is always available.
local function tableNonEmpty(t)
    if type(t) ~= "table" then return false end
    for _ in pairs(t) do return true end
    return false
end

-- TextManager:MeasureStringX is a Java member; index it first (a missing member
-- must never reach pcall -- on Kahlua2 pcall(nil, ...) throws
-- "Object tried to call nil in pcall" before it can protect anything) and fall
-- back to a rough estimate when the build does not expose it.
local function measureX(tm, font, text)
    if type(text) ~= "string" then text = tostring(text or "") end
    if tm ~= nil then
        local m = tm.MeasureStringX
        if m ~= nil then
            local ok, v = pcall(m, tm, font, text)
            if ok and type(v) == "number" then return v end
        end
    end
    return #text * 6
end

local function textManager()
    if type(getTextManager) ~= "function" then return nil end
    local ok, tm = pcall(getTextManager)
    if ok and tm ~= nil then return tm end
    return nil
end

-- Font height probe shared by UI:render and UI:renderPreview.
local function fontHeight(tm, font, fallback)
    if tm ~= nil then
        local m = tm.getFontHeight
        if m ~= nil then
            local ok, val = pcall(m, tm, font)
            if ok and type(val) == "number" then return val end
        end
    end
    return fallback
end

local function wrapText(text, font, maxWidth)
    if type(text) ~= "string" then text = tostring(text or "") end
    local lines = {}
    local tm = textManager()
    for para in string.gmatch(text, "[^\n]+") do
        local line = ""
        for word in string.gmatch(para, "%S+") do
            local trial = (line == "") and word or (line .. " " .. word)
            if measureX(tm, font, trial) > maxWidth and line ~= "" then
                table.insert(lines, line)
                line = word
            else
                line = trial
            end
        end
        if line ~= "" then table.insert(lines, line) end
    end
    return lines
end

-- ============================ settings list ============================
local List = ISPanel:derive("HyperionPZList")
PZ.List = List

function List:new(x, y, w, h)
    local o = ISPanel:new(x, y, w, h)
    setmetatable(o, self)
    self.__index = self
    o.backgroundColor = { r = 0.09, g = 0.10, b = 0.13, a = 1 }
    o.borderColor = { r = 0.16, g = 0.20, b = 0.26, a = 1 }
    o.scroll = 0
    o.contentH = 0
    o.rows = {}
    o.regions = {}
    o.ui = nil
    return o
end

function List:create()
    self:setAnchorLeft(true)
    self:setAnchorTop(true)
    self:buildRows()
end

function List:buildRows()
    self.rows = {}
    local y = 0
    for _, group in ipairs(PZ.groups or {}) do
        table.insert(self.rows, { type = "header", group = group, y = y })
        y = y + HEADER_H
        for _, def in ipairs(PZ.settings or {}) do
            if def.group == group then
                table.insert(self.rows, { type = "setting", def = def, y = y })
                y = y + ROW_H
            end
        end
        y = y + 8
    end
    self:setScrollHeight(y)
end

-- total scrollable content height = sum of row heights
function List:setScrollHeight(h)
    self.contentH = h
    if self.scroll > self:maxScroll() then self.scroll = self:maxScroll() end
end

function List:maxScroll()
    local m = self.contentH - self:getHeight()
    if m < 0 then m = 0 end
    return m
end

function List:addRegion(x, y, w, h, kind, id, tip)
    table.insert(self.regions, { x = x, y = y, w = w, h = h, kind = kind, id = id, tip = tip })
end

function List:regionAt(x, y)
    for i = #self.regions, 1, -1 do
        local r = self.regions[i]
        if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
            return r
        end
    end
    return nil
end

function List:render()
    ISPanel.render(self)
    local ok, err = pcall(function()
    self.regions = {}
    local w, h = self:getWidth(), self:getHeight()
    local mx = getMouseX() - self:getAbsoluteX()
    local my = getMouseY() - self:getAbsoluteY()
    local small = UIFont.Small
    local tm = textManager()
    local state = PZ.adaptiveState

    -- stencil: rows never draw outside the list viewport
    if self.setStencilRect ~= nil then self:setStencilRect(0, 0, w, h) end
    for _, row in ipairs(self.rows) do
        local ry = row.y - self.scroll
        if ry + HEADER_H >= 0 and ry <= h then
            if row.type == "header" then
                self:drawRect(0, ry, w, HEADER_H - 4, 1, 0.13, 0.16, 0.22)
                self:drawText(PZ.t("group_" .. row.group), 8, ry + 5,
                    C_ACCENT.r, C_ACCENT.g, C_ACCENT.b, 1, small)
            else
                local def = row.def
                local avail = callOr(PZ.available, def) == true
                local v = self.ui and self.ui.vals[def.id] or nil
                local orig = (PZ.cfg and PZ.cfg.orig) and PZ.cfg.orig[def.id] or nil
                local changed = avail and orig ~= nil and v ~= nil and v ~= orig
                local lowered = state ~= nil and state.engaged
                    and state.saved ~= nil and state.saved[def.id] ~= nil
                local hover = avail and mx >= 0 and mx <= w and my >= ry and my <= ry + ROW_H
                    and my >= 0 and my <= h
                if hover then
                    self:drawRect(0, ry, w, ROW_H, 0.22, C_ACCENT.r, C_ACCENT.g, C_ACCENT.b)
                end
                if changed then
                    self:drawRect(0, ry + 2, 3, ROW_H - 4, 1, C_ACCENT.r, C_ACCENT.g, C_ACCENT.b)
                end
                local name = PZ.t("s_" .. def.id)
                    .. (def.restart and " *" or "")
                    .. (def.experimental and " [E]" or "")
                local tr = avail and C_TEXT.r or 0.35
                local tg = avail and C_TEXT.g or 0.37
                local tb = avail and C_TEXT.b or 0.40
                self:drawText(name, 10, ry + 5, tr, tg, tb, 1, small)
                if lowered then
                    local nw = measureX(tm, small, name)
                    self:drawText("[A]", 14 + nw, ry + 5, C_ORANGE.r, C_ORANGE.g, C_ORANGE.b, 1, small)
                end
                local vlabel = avail and (callOr(PZ.valueLabel, def, v) or "?") or PZ.t("unavailable")
                local vw = measureX(tm, small, vlabel)
                local vx = w - 52 - vw
                local vr, vg, vb = C_GREEN.r, C_GREEN.g, C_GREEN.b
                if changed then vr, vg, vb = C_ACCENT.r, C_ACCENT.g, C_ACCENT.b end
                if not avail then vr, vg, vb = 0.4, 0.42, 0.45 end
                if def.kind == "bool" and avail then
                    if v == 1 then
                        self:drawRect(vx - 22, ry + 6, 14, 14, 1, C_GREEN.r, C_GREEN.g, C_GREEN.b)
                    else
                        self:drawRectBorder(vx - 22, ry + 6, 14, 14, 1, 0.45, 0.48, 0.52)
                    end
                end
                self:drawText(vlabel, vx, ry + 5, vr, vg, vb, 1, small)
                if avail then
                    self:drawText("<", vx - (def.kind == "bool" and 44 or 20), ry + 5,
                        C_DIM.r, C_DIM.g, C_DIM.b, 0.9, small)
                    self:drawText(">", w - 40, ry + 5, C_DIM.r, C_DIM.g, C_DIM.b, 0.9, small)
                    local tip = nil
                    if hover then
                        tip = PZ.t("s_" .. def.id) .. "\n" .. PZ.t("t_" .. def.id)
                        if def.restart then tip = tip .. "\n" .. PZ.t("restartTip") end
                        if def.experimental then tip = tip .. "\n" .. PZ.t("expTip") end
                        if lowered then tip = tip .. "\n" .. PZ.t("adaptiveMarkTip") end
                        if changed then tip = tip .. "\n" .. PZ.t("changedTip") end
                    end
                    self:addRegion(0, ry, w - 46, ROW_H, "setting", def.id, tip)
                    if hover and self.ui then self.ui.hoverTip = tip end
                    if changed then
                        local rHover = mx >= w - 24 and mx <= w - 8 and my >= ry and my <= ry + ROW_H
                        self:drawRect(w - 24, ry + 4, 16, 18, 1,
                            rHover and 0.55 or 0.25, 0.30, 0.16)
                        self:drawTextCentre("R", w - 16, ry + 5, 1, 1, 1, 1, small)
                        self:addRegion(w - 24, ry, 16, ROW_H, "reset", def.id, PZ.t("rowResetTip"))
                    end
                end
            end
        end
    end
    if self.clearStencilRect ~= nil then self:clearStencilRect() end

    -- scrollbar
    if self:maxScroll() > 0 then
        local barH = math.max(30, h * h / self.contentH)
        local barY = (h - barH) * (self.scroll / self:maxScroll())
        self:drawRect(w - 6, 0, 6, h, 1, 0.12, 0.13, 0.16)
        self:drawRect(w - 6, barY, 6, barH, 1, 0.35, 0.42, 0.52)
    end
    end)
    if not ok then
        print("[HyperionPZ] List render error: " .. tostring(err))
    end
end

function List:onMouseWheel(del)
    self.scroll = self.scroll + del * 48
    if self.scroll < 0 then self.scroll = 0 end
    if self.scroll > self:maxScroll() then self.scroll = self:maxScroll() end
    return true
end

function List:clickRegion(x, y, dir)
    local r = self:regionAt(x, y)
    if not r then return false end
    local ui = self.ui
    if r.kind == "setting" then
        local def = PZ.settingsById[r.id]
        local cur = ui.vals[r.id]
        local nv = PZ.cycleValue(def, cur, dir)
        local ok, restart = PZ.setCustom(r.id, nv)
        if ok then
            ui:refreshVals()
            ui:setStatus(restart and PZ.t("restartTip") or PZ.t("saved"))
        end
    elseif r.kind == "reset" then
        local ok = PZ.resetSetting(r.id)
        if ok then
            ui:refreshVals()
            ui:setStatus(PZ.t("settingReset"))
        end
    end
    return true
end

function List:onMouseDown(x, y)
    return self:clickRegion(x, y, 1)
end

function List:onRightMouseDown(x, y)
    return self:clickRegion(x, y, -1)
end

-- ============================ main window ============================
local UI = ISPanel:derive("HyperionPZUI")
PZ.UI = UI

function UI:new(x, y, w, h)
    local o = ISPanel:new(x, y, w, h)
    setmetatable(o, self)
    self.__index = self
    o.backgroundColor = { r = 0.06, g = 0.07, b = 0.09, a = 0.97 }
    o.borderColor = { r = 0.22, g = 0.28, b = 0.36, a = 1 }
    o.vals = {}
    o.regions = {}
    o.status = nil
    o.statusTime = 0
    o.hoverTip = nil
    o.preview = nil
    o.list = nil
    return o
end

function UI:create()
    self:setAnchorLeft(true)
    self:setAnchorTop(true)
    -- build the list only after ensureLoaded()/settingsById are ready
    PZ.ensureLoaded()
    self.list = List:new(LIST_X, LIST_Y, self:getWidth() - LIST_X - 14, self:listViewH())
    self.list.ui = self
    self.list:initialise()
    self.list:instantiate()
    self:addChild(self.list)
    self:refreshVals()
end

function UI:refreshVals()
    PZ.ensureLoaded()
    for _, def in ipairs(PZ.settings) do
        self.vals[def.id] = PZ.getValue(def)
    end
end

function UI:listViewH()
    return self:getHeight() - LIST_Y - BOTTOM_H
end

-- B42's ISUI can run create() before the panel has real dimensions (or skip
-- create entirely), leaving the settings list nil or zero/negative-sized: the
-- right column then draws nothing and clicks fall through to the main panel.
-- Build/repair the list lazily at render time, when sizes are final.
function UI:ensureList()
    local w = self:getWidth() - LIST_X - 14
    local h = self:listViewH()
    if w <= 0 or h <= 0 then return end
    if not self.list then
        self.list = List:new(LIST_X, LIST_Y, w, h)
        self.list.ui = self
        self.list:initialise()
        self.list:instantiate()
        self:addChild(self.list)
    end
    if self.list:getWidth() ~= w then self.list:setWidth(w) end
    if self.list:getHeight() ~= h then self.list:setHeight(h) end
end

function UI:setStatus(msg)
    self.status = msg
    self.statusTime = os.time()
end

function UI:addRegion(x, y, w, h, kind, id, tip)
    table.insert(self.regions, { x = x, y = y, w = w, h = h, kind = kind, id = id, tip = tip })
end

function UI:regionAt(x, y)
    for i = #self.regions, 1, -1 do
        local r = self.regions[i]
        if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
            return r
        end
    end
    return nil
end

function UI:openPreview(name)
    self.preview = { name = name, diff = PZ.presetDiff(name) }
    if self.list then self.list:setVisible(false) end
end

function UI:closePreview()
    self.preview = nil
    if self.list then self.list:setVisible(true) end
end

function UI:render()
    ISPanel.render(self)
    local ok, err = pcall(function()
    self.regions = {}
    self.hoverTip = nil

    -- v1.8.1: drive the benchmark from the window render as well (1 s gate).
    -- OnTick alone never advances phases in the main menu; the window is the
    -- only place bench progress is visible, so its render is a valid driver.
    if PZ.benchTick and PZ.bench and PZ.bench.phase ~= "idle" then
        local bn = os.time()
        if bn ~= (PZ._benchUiGate or 0) then
            PZ._benchUiGate = bn
            local okB, errB = pcall(PZ.benchTick)
            if not okB then print("[HyperionPZ] bench error: " .. tostring(errB)) end
        end
    end

    -- Preset buttons FIRST: nothing above this line may throw. On Build 42's
    -- Kahlua2 a nil member call aborts the whole render closure even inside
    -- pcall; when that happens before the buttons' click regions are
    -- registered, every preset click is dead (console shows regions=6 instead
    -- of 9+). Drawing and registering them here guarantees the regions exist on
    -- every frame, whatever happens in the rest of render().
    local mx = getMouseX() - self:getAbsoluteX()
    local my = getMouseY() - self:getAbsoluteY()

    -- v1.3.0: check if we should throttle heavy UI computations
    local throttled = shouldThrottle(mx, my)

    local small = UIFont.Small
    local medium = UIFont.Medium
    self:drawText(PZ.t("presets"), 14, 58, C_TEXT.r, C_TEXT.g, C_TEXT.b, 1, medium)
    local py = 82
    for _, name in ipairs(PZ.presetOrder or {}) do
        local col = PRESET_COLORS[name] or { r = 0.5, g = 0.5, b = 0.5 }
        local hover = mx >= 14 and mx <= LEFT_W and my >= py and my <= py + 36
        local active = PZ.cfg and PZ.cfg.preset == name
        local a = active and 0.85 or (hover and 0.55 or 0.28)
        self:drawRect(14, py, LEFT_W - 14, 36, a, col.r, col.g, col.b)
        self:drawRectBorder(14, py, LEFT_W - 14, 36, active and 1 or 0.4, col.r, col.g, col.b)
        self:drawText(PZ.t("preset_" .. name), 24, py + 9, 1, 1, 1, 1, small)
        -- v1.3.0: cache preset tooltip string (avoids re-concatenating each frame)
        if not throttled or not self._presetTipCache then
            if not self._presetTipCache then self._presetTipCache = {} end
            self._presetTipCache[name] = PZ.t("preset_" .. name) .. "\n" .. PZ.t("preset_" .. name .. "_desc")
        end
        self:addRegion(14, py, LEFT_W - 14, 36, "preset", name, self._presetTipCache[name])
        py = py + 42
    end

    -- Core.lua failed to load (or an older build renamed the engine API):
    -- draw a single line instead of throwing a nil call on every frame.
    if not PZ.settings or not PZ.settingsById then
        self:drawText("[HyperionPZ] settings engine not loaded - see console.txt",
            14, 14, 1, 0.55, 0.45, 0.45, 1, small)
        return
    end

    local w, h = self:getWidth(), self:getHeight()
    local tm = textManager()
    -- Font height without obj:method(): on Kahlua2 a nil member makes the whole
    -- render (and with it every click region) abort, which is why the preset
    -- buttons stopped responding.
    local fh = 12
    if tm ~= nil then
        local m = tm.getFontHeight
        if m ~= nil then
            local ok, val = pcall(m, tm, small)
            if ok and type(val) == "number" then fh = val end
        end
    end

    -- title bar
    self:drawRect(0, 0, w, 46, 1, 0.10, 0.12, 0.16)
    self:drawText(PZ.t("title"), 14, 6, C_ACCENT.r, C_ACCENT.g, C_ACCENT.b, 1, medium)
    self:drawText(PZ.t("subtitle") .. "  |  v" .. PZ.version, 14, 27, C_DIM.r, C_DIM.g, C_DIM.b, 1, small)

    -- live FPS / frametime in the header. FpsMeter.lua may not be loaded and a
    -- nil function aborts the render, so every call is existence-checked and
    -- wrapped in pcall; a failure leaves the field empty ("--").
    local fps = nil
    local ft = nil
    if type(PZ.getMeasuredFPS) == "function" then
        local ok, v = pcall(PZ.getMeasuredFPS)
        if ok then fps = v end
    end
    if type(PZ.getMeasuredFrameTime) == "function" then
        local ok, v = pcall(PZ.getMeasuredFrameTime)
        if ok then ft = v end
    end
    local fpsTxt = PZ.t("fpsLabel") .. ": " .. (fps and string.format("%.0f", fps) or "--")
        .. "  |  " .. (ft and string.format("%.1f ms", ft) or "-- ms")
    local st = PZ.getFrameStats and PZ.getFrameStats() or nil
    if st and type(st.p95ms) == "number" then
        fpsTxt = fpsTxt .. string.format("  |  p95 %d ms  |  1%% low %.0f", st.p95ms, st.low1)
    end
    local fw = measureX(tm, small, fpsTxt)
    self:drawText(fpsTxt, w - fw - 52, 14, C_GREEN.r, C_GREEN.g, C_GREEN.b, 1, small)

    -- close button
    local cbx, cby, cbw = w - 38, 8, 28
    local cbHover = mx >= cbx and mx <= cbx + cbw and my >= cby and my <= cby + cbw
    self:drawRect(cbx, cby, cbw, cbw, 1, cbHover and 0.75 or 0.35, 0.15, 0.15)
    self:drawTextCentre("X", cbx + cbw / 2, cby + 5, 1, 1, 1, 1, medium)
    self:addRegion(cbx, cby, cbw, cbw, "close")

    -- current preset + description (the preset buttons themselves are drawn
    -- and registered at the very top of render(), see above)
    py = py + 6
    local curName = PZ.t("none")
    if PZ.cfg and PZ.cfg.preset then
        curName = PZ.t("preset_" .. PZ.cfg.preset)
    elseif PZ.cfg and tableNonEmpty(PZ.cfg.custom) then
        curName = PZ.t("custom")
    end
    self:drawText(PZ.t("current") .. ": " .. curName, 14, py, C_ACCENT.r, C_ACCENT.g, C_ACCENT.b, 1, small)
    py = py + fh + 6
    if PZ.cfg and PZ.cfg.preset then
        -- v1.3.0: cache the wrapped description lines
        if not throttled or not self._descCache then
            if not self._descCache then self._descCache = {} end
            local desc = PZ.t("preset_" .. PZ.cfg.preset .. "_desc")
            self._descCache[desc] = self._descCache[desc] or wrapText(desc, small, LEFT_W - 18)
        end
        local lines = self._descCache[PZ.t("preset_" .. PZ.cfg.preset .. "_desc")] or {}
        for i = 1, math.min(#lines, 3) do
            self:drawText(lines[i], 14, py, C_DIM.r, C_DIM.g, C_DIM.b, 1, small)
            py = py + fh + 2
        end
    end

    -- adaptive mode checkbox (experimental)
    local ay = h - BOTTOM_H - 96
    local ady = ay - 26
    local adHover = mx >= 14 and mx <= LEFT_W and my >= ady and my <= ady + 22
    local adChecked = PZ.cfg and PZ.cfg.adaptive
    self:drawRect(14, ady + 3, 16, 16, 1, 0.15, 0.17, 0.21)
    self:drawRectBorder(14, ady + 3, 16, 16, 1, 0.4, 0.45, 0.5)
    if adChecked then
        self:drawRect(17, ady + 6, 10, 10, 1, C_ORANGE.r, C_ORANGE.g, C_ORANGE.b)
    end
    self:drawText(PZ.t("adaptive") .. " [E]", 38, ady + 2,
        adHover and 1 or C_ORANGE.r, adHover and 1 or C_ORANGE.g, adHover and 1 or C_ORANGE.b, 1, small)
    if not throttled or not self._adaptiveTipCache then
        self._adaptiveTipCache = PZ.t("adaptive") .. "\n" .. PZ.t("adaptiveDesc") .. "\n" .. PZ.t("expTip")
    end
    self:addRegion(14, ady, LEFT_W - 14, 22, "adaptive", nil, self._adaptiveTipCache)

    -- auto-apply checkbox
    local aHover = mx >= 14 and mx <= LEFT_W and my >= ay and my <= ay + 22
    local checked = PZ.cfg and PZ.cfg.autoApply
    self:drawRect(14, ay + 3, 16, 16, 1, 0.15, 0.17, 0.21)
    self:drawRectBorder(14, ay + 3, 16, 16, 1, 0.4, 0.45, 0.5)
    if checked then
        self:drawRect(17, ay + 6, 10, 10, 1, C_GREEN.r, C_GREEN.g, C_GREEN.b)
    end
    self:drawText(PZ.t("autoApply"), 38, ay + 2,
        aHover and 1 or C_TEXT.r, aHover and 1 or C_TEXT.g, aHover and 1 or C_TEXT.b, 1, small)
    self:addRegion(14, ay, LEFT_W - 14, 22, "auto")

    -- restore button
    local ry = ay + 30
    local rHover = mx >= 14 and mx <= LEFT_W and my >= ry and my <= ry + 28
    self:drawRect(14, ry, LEFT_W - 14, 28, 1, rHover and 0.45 or 0.25, 0.20, 0.12)
    self:drawRectBorder(14, ry, LEFT_W - 14, 28, 0.6, C_ORANGE.r, C_ORANGE.g, C_ORANGE.b)
    self:drawTextCentre(PZ.t("restore"), 14 + (LEFT_W - 14) / 2, ry + 6, 1, 1, 1, 1, small)
    self:addRegion(14, ry, LEFT_W - 14, 28, "restore")

    -- language note (follows the game language)
    local ly = ry + 34
    self:drawText(PZ.t("langNote"), 14, ly, C_DIM.r, C_DIM.g, C_DIM.b, 1, small)

    -- right column header + availability counter
    local listW = w - LIST_X - 14
    self:drawText(PZ.t("settings"), LIST_X, 58, C_TEXT.r, C_TEXT.g, C_TEXT.b, 1, medium)
    local cnt = 0
    if type(PZ.availableCount) == "function" then
        local ok, v = pcall(PZ.availableCount)
        if ok and type(v) == "number" then cnt = v end
    end
    local cntTxt = PZ.t("availableCount") .. ": " .. cnt .. "/" .. #PZ.settings
    self:drawText(cntTxt, LIST_X + 170, 62,
        cnt > 0 and C_GREEN.r or C_ORANGE.r, cnt > 0 and C_GREEN.g or C_ORANGE.g,
        cnt > 0 and C_GREEN.b or C_ORANGE.b, 1, small)
    -- v1.7.0 benchmark control (header right)
    local bx, by2, bw2, bh2 = w - 150, 56, 132, 22
    local b = PZ.bench
    if b and b.phase ~= "idle" and b.phase ~= "done" then
        self:drawRect(bx, by2, bw2, bh2, 0.6, 0.2, 0.3, 0.4)
        self:drawTextCentre(PZ.t("benchRunning"), bx + bw2 / 2, by2 + 5, 1, 1, 1, 1, small)
        self:addRegion(bx, by2, bw2, bh2, "benchCancel", nil, PZ.t("previewCancel"))
    elseif b and b.phase == "done" then
        self:drawRect(bx, by2, 62, bh2, 0.7, 0.2, 0.55, 0.3)
        self:drawTextCentre(PZ.t("benchKeep"), bx + 31, by2 + 5, 1, 1, 1, 1, small)
        self:addRegion(bx, by2, 62, bh2, "benchKeep")
        self:drawRect(bx + 70, by2, 62, bh2, 0.7, 0.55, 0.3, 0.2)
        self:drawTextCentre(PZ.t("benchRevert"), bx + 101, by2 + 5, 1, 1, 1, 1, small)
        self:addRegion(bx + 70, by2, 62, bh2, "benchRevert")
    else
        local bHover = mx >= bx and mx <= bx + bw2 and my >= by2 and my <= by2 + bh2
        self:drawRect(bx, by2, bw2, bh2, bHover and 0.6 or 0.3, 0.25, 0.4, 0.6)
        self:drawTextCentre(PZ.t("bench"), bx + bw2 / 2, by2 + 5, 1, 1, 1, 1, small)
        self:addRegion(bx, by2, bw2, bh2, "bench")
    end
    self:drawText(PZ.t("restartNote") .. "   " .. PZ.t("expNote"), LIST_X, 78,
        C_ORANGE.r, C_ORANGE.g, C_ORANGE.b, 0.9, small)

    -- restart banner
    local nRestart = 0
    for _, _ in pairs(PZ.pendingRestart or {}) do nRestart = nRestart + 1 end
    if nRestart > 0 then
        self:drawRect(LIST_X + 330, 74, listW - 330, 18, 0.9, 0.45, 0.30, 0.10)
        self:drawText(PZ.t("restartBanner") .. " " .. nRestart, LIST_X + 338, 76, 1, 0.85, 0.5, 1, small)
    end

    -- settings list or preset diff preview
    if self.preview then
        self:renderPreview(LIST_X, LIST_Y, listW, self:listViewH(), small)
    else
        self:ensureList()
        if self.list then
            if #self.list.rows == 0 then self.list:buildRows() end
            self.list:setVisible(true)
            self.list:render()
        end
    end

    -- preset hover tooltip takes priority
    local hr = self:regionAt(mx, my)
    local tip = self.hoverTip
    if hr and hr.tip and hr.kind == "preset" then tip = hr.tip end

    -- bottom info bar
    local by = h - BOTTOM_H
    self:drawRect(0, by, w, BOTTOM_H, 1, 0.08, 0.09, 0.12)
    self:drawRect(0, by, w, 1, 1, 0.22, 0.28, 0.36)
    local info = ""
    if PZ.bench and PZ.bench.phase == "done" and PZ.bench.report then
        info = table.concat(PZ.bench.report, "\n")
    elseif tip then
        info = tip
    elseif type(PZ.adaptiveStatusText) == "function" then
        local ok, v = pcall(PZ.adaptiveStatusText)
        if ok and type(v) == "string" then info = v end
    end
    -- v1.3.0: cache wrapped info text (expensive: uses Java measure per word)
    if not throttled or not self._infoWrapCache or self._infoWrapSrc ~= info then
        if not self._infoWrapCache then self._infoWrapCache = {} end
        self._infoWrapSrc = info
        self._infoWrapCache = wrapText(info, small, w - 28)
    end
    local lines = self._infoWrapCache
    local ty = by + 8
    for i = 1, math.min(#lines, 4) do
        local isFirst = (i == 1 and tip ~= nil)
        self:drawText(lines[i], 14, ty,
            isFirst and C_ACCENT.r or C_TEXT.r,
            isFirst and C_ACCENT.g or C_TEXT.g,
            isFirst and C_ACCENT.b or C_TEXT.b, 1, small)
        ty = ty + fh + 2
    end
    self:drawText(PZ.t("scrollHint"), 14, h - fh - 8, C_DIM.r, C_DIM.g, C_DIM.b, 1, small)

    -- status message
    if self.status and os.time() - self.statusTime < 6 then
        local sw = measureX(tm, small, self.status)
        self:drawRect(w - sw - 28, by - 26, sw + 18, 22, 0.9, 0.10, 0.30, 0.15)
        self:drawText(self.status, w - sw - 19, by - 23, 0.6, 1, 0.7, 1, small)
    end
    end)
    if not ok then
        print("[HyperionPZ] UI render error: " .. tostring(err))
    end
end

function UI:renderPreview(x, y, w, h, font)
    if not PZ.settingsById then return end
    local tm = textManager()
    local fh = fontHeight(tm, font, 12)
    self:drawRect(x, y, w, h, 1, 0.10, 0.11, 0.15)
    self:drawRectBorder(x, y, w, h, 1, C_ACCENT.r, C_ACCENT.g, C_ACCENT.b)
    self:drawText(PZ.t("previewTitle") .. ": " .. PZ.t("preset_" .. self.preview.name),
        x + 12, y + 10, C_ACCENT.r, C_ACCENT.g, C_ACCENT.b, 1, font)
    local diff = self.preview.diff
    local maxRows = math.floor((h - 80) / (fh + 4))
    local ty = y + 34
    if #diff == 0 then
        self:drawText(PZ.t("previewEmpty"), x + 12, ty, C_TEXT.r, C_TEXT.g, C_TEXT.b, 1, font)
    end
    for i = 1, math.min(#diff, maxRows) do
        local d = diff[i]
        local def = PZ.settingsById[d.id]
        local line = PZ.t("s_" .. d.id) .. ": " .. (callOr(PZ.valueLabel, def, d.from) or "?")
            .. " -> " .. (callOr(PZ.valueLabel, def, d.to) or "?")
        self:drawText(line, x + 12, ty, C_TEXT.r, C_TEXT.g, C_TEXT.b, 1, font)
        ty = ty + fh + 4
    end
    if #diff > maxRows then
        self:drawText(PZ.t("previewMore") .. " " .. (#diff - maxRows), x + 12, ty,
            C_DIM.r, C_DIM.g, C_DIM.b, 1, font)
    end
    local bw, bh = 120, 26
    local ax, ay2 = x + w - bw * 2 - 24, y + h - bh - 12
    local cx = x + w - bw - 12
    self:drawRect(ax, ay2, bw, bh, 1, 0.20, 0.55, 0.30)
    self:drawTextCentre(PZ.t("previewApply"), ax + bw / 2, ay2 + 5, 1, 1, 1, 1, font)
    self:addRegion(ax, ay2, bw, bh, "previewApply", self.preview.name)
    self:drawRect(cx, ay2, bw, bh, 1, 0.35, 0.20, 0.15)
    self:drawTextCentre(PZ.t("previewCancel"), cx + bw / 2, ay2 + 5, 1, 1, 1, 1, font)
    self:addRegion(cx, ay2, bw, bh, "previewCancel")
end

function UI:onMouseWheel(del)
    if self.list then
        local mx = getMouseX() - self:getAbsoluteX()
        local my = getMouseY() - self:getAbsoluteY()
        if mx >= LIST_X and my >= LIST_Y and my <= LIST_Y + self:listViewH() then
            return self.list:onMouseWheel(del)
        end
    end
    return false
end

function UI:clickRegion(x, y, dir)
    local r = self:regionAt(x, y)
    if not r then
        -- B42 child hit-testing can miss the list panel; forward manually.
        if self.list and x >= LIST_X and x <= self:getWidth() - 14
            and y >= LIST_Y and y <= LIST_Y + self:listViewH() then
            return self.list:clickRegion(x - LIST_X, y - LIST_Y, dir)
        end
        return false
    end
    if r.kind == "close" then
        PZ.closeUI()
    elseif r.kind == "preset" then
        self:openPreview(r.id)
    elseif r.kind == "previewApply" then
        local name = r.id
        self:closePreview()
        local _, restart = PZ.applyPreset(name)
        self:refreshVals()
        local msg = PZ.t("appliedPreset") .. ": " .. PZ.t("preset_" .. name)
        if restart then msg = msg .. " | " .. PZ.t("restartTip") end
        self:setStatus(msg)
    elseif r.kind == "previewCancel" then
        self:closePreview()
    elseif r.kind == "auto" then
        PZ.ensureLoaded()
        PZ.cfg.autoApply = not PZ.cfg.autoApply
        PZ._cfgDirty = true
        PZ.saveConfig()
        self:setStatus(PZ.t("saved"))
    elseif r.kind == "adaptive" then
        PZ.ensureLoaded()
        PZ.cfg.adaptive = not PZ.cfg.adaptive
        if not PZ.cfg.adaptive then PZ.adaptiveReset() end
        PZ._cfgDirty = true
        PZ.saveConfig()
        self:refreshVals()
        self:setStatus(PZ.t("saved"))
    elseif r.kind == "restore" then
        PZ.restoreOriginals()
        self:refreshVals()
        self:setStatus(PZ.t("restored"))
    elseif r.kind == "bench" then
        local name = (PZ.cfg and PZ.cfg.preset) or "ultraperf"
        local okB, why = PZ.benchStart(name)
        if okB then self:setStatus(PZ.t("benchHint"))
        elseif why == "needGame" then self:setStatus(PZ.t("benchNeedGame")) end
    elseif r.kind == "benchCancel" then
        PZ.bench.phase = "idle"
        PZ.bench.report = nil
        self:setStatus(PZ.t("previewCancel"))
    elseif r.kind == "benchKeep" then
        PZ.bench.phase = "idle" PZ.bench.report = nil
        self:setStatus(PZ.t("saved"))
    elseif r.kind == "benchRevert" then
        local prev = PZ.bench.prevPreset
        PZ.bench.phase = "idle" PZ.bench.report = nil
        if prev and PZ.presets[prev] then PZ.applyPreset(prev) else PZ.restoreOriginals() end
        self:refreshVals()
        self:setStatus(PZ.t("restored"))
    end
    return true
end

function UI:onMouseDown(x, y)
    return self:clickRegion(x, y, 1)
end

function UI:onRightMouseDown(x, y)
    return self:clickRegion(x, y, -1)
end

function PZ.openUI()
    -- Core.lua may have failed to load: index the entry points first instead of
    -- dying with "Object tried to call nil" when the user presses the button.
    if type(PZ.ensureLoaded) ~= "function" or type(PZ.snapshotOriginals) ~= "function" then
        print("[HyperionPZ] Core.lua is not loaded - settings window unavailable")
        return
    end
    -- UI is built only after the config is loaded and settingsById is filled
    PZ.ensureLoaded()
    PZ.snapshotOriginals()
    local core = coreObj()
    if core == nil then
        print("[HyperionPZ] Core not available - cannot open UI")
        return
    end
    local sw = callOr(core.getScreenWidth, core) or 1920
    local sh = callOr(core.getScreenHeight, core) or 1080
    local w, h = 860, 620
    if w > sw - 20 then w = sw - 20 end
    if h > sh - 20 then h = sh - 20 end
    if not PZ.ui then
        PZ.ui = UI:new(math.floor((sw - w) / 2), math.floor((sh - h) / 2), w, h)
        PZ.ui:initialise()
        PZ.ui:instantiate()
    end
    PZ.ui:refreshVals()
    PZ.ui:closePreview()
    PZ.ui:setVisible(true)
    PZ.ui:addToUIManager()
    if PZ.ui.bringToTop then PZ.ui:bringToTop() end
    if PZ.invalidateLang then PZ.invalidateLang() else PZ._langCache = nil end
    local lst = PZ.ui.list
    print("[HyperionPZ] UI opened v" .. tostring(PZ.version)
        .. ": settings=" .. tostring(#PZ.settings)
        .. " list=" .. tostring(lst ~= nil)
        .. " rows=" .. tostring(lst and #lst.rows or -1)
        .. " listH=" .. tostring(lst and lst:getHeight() or -1))
end

function PZ.closeUI()
    if PZ.ui then
        PZ.ui:setVisible(false)
        PZ.ui:removeFromUIManager()
    end
end

function PZ.toggleUI()
    if PZ.ui and PZ.ui:getIsVisible() then
        PZ.closeUI()
    else
        PZ.openUI()
    end
end
