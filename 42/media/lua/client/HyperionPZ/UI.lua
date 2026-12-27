-- HyperionPZ: settings window (custom-rendered, scrollable, with tooltips)
HyperionPZ = HyperionPZ or {}
local PZ = HyperionPZ

local UI = ISPanel:derive("HyperionPZUI")
PZ.UI = UI

local LEFT_W = 250
local LIST_X = LEFT_W + 16
local LIST_Y = 84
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

local function wrapText(text, font, maxWidth)
    local lines = {}
    local tm = getTextManager()
    for para in string.gmatch(text, "[^\n]+") do
        local line = ""
        for word in string.gmatch(para, "%S+") do
            local trial = (line == "") and word or (line .. " " .. word)
            if tm:MeasureStringX(font, trial) > maxWidth and line ~= "" then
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

function UI:new(x, y, w, h)
    local o = ISPanel:new(x, y, w, h)
    setmetatable(o, self)
    self.__index = self
    o.backgroundColor = { r = 0.06, g = 0.07, b = 0.09, a = 0.97 }
    o.borderColor = { r = 0.22, g = 0.28, b = 0.36, a = 1 }
    o.scroll = 0
    o.vals = {}
    o.regions = {}
    o.rows = {}
    o.contentH = 0
    o.status = nil
    o.statusTime = 0
    return o
end

function UI:create()
    self:setAnchorLeft(true)
    self:setAnchorTop(true)
    local y = 0
    for _, group in ipairs(PZ.groups) do
        table.insert(self.rows, { type = "header", group = group, y = y })
        y = y + HEADER_H
        for _, def in ipairs(PZ.settings) do
            if def.group == group then
                table.insert(self.rows, { type = "setting", def = def, y = y })
                y = y + ROW_H
            end
        end
        y = y + 8
    end
    self.contentH = y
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

function UI:maxScroll()
    local m = self.contentH - self:listViewH()
    if m < 0 then m = 0 end
    return m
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

function UI:render()
    ISPanel.render(self)
    self.regions = {}

    local w = self:getWidth()
    local h = self:getHeight()
    local mx = getMouseX() - self:getAbsoluteX()
    local my = getMouseY() - self:getAbsoluteY()
    local small = UIFont.Small
    local medium = UIFont.Medium
    local fh = getTextManager():getFontHeight(small)

    -- title bar
    self:drawRect(0, 0, w, 46, 1, 0.10, 0.12, 0.16)
    self:drawText(PZ.t("title"), 14, 6, C_ACCENT.r, C_ACCENT.g, C_ACCENT.b, 1, medium)
    self:drawText(PZ.t("subtitle") .. "  |  v" .. PZ.version, 14, 27, C_DIM.r, C_DIM.g, C_DIM.b, 1, small)

    -- close button
    local cbx, cby, cbw = w - 38, 8, 28
    local cbHover = mx >= cbx and mx <= cbx + cbw and my >= cby and my <= cby + cbw
    self:drawRect(cbx, cby, cbw, cbw, 1, cbHover and 0.75 or 0.35, 0.15, 0.15)
    self:drawTextCentre("X", cbx + cbw / 2, cby + 5, 1, 1, 1, 1, medium)
    self:addRegion(cbx, cby, cbw, cbw, "close")

    -- left column: presets
    self:drawText(PZ.t("presets"), 14, 58, C_TEXT.r, C_TEXT.g, C_TEXT.b, 1, medium)
    local py = 82
    for _, name in ipairs(PZ.presetOrder) do
        local col = PRESET_COLORS[name]
        local hover = mx >= 14 and mx <= 14 + LEFT_W - 14 and my >= py and my <= py + 36
        local active = PZ.cfg and PZ.cfg.preset == name
        local a = active and 0.85 or (hover and 0.55 or 0.28)
        self:drawRect(14, py, LEFT_W - 14, 36, a, col.r, col.g, col.b)
        self:drawRectBorder(14, py, LEFT_W - 14, 36, active and 1 or 0.4, col.r, col.g, col.b)
        self:drawText(PZ.t("preset_" .. name), 24, py + 9, 1, 1, 1, 1, small)
        self:addRegion(14, py, LEFT_W - 14, 36, "preset", name,
            PZ.t("preset_" .. name) .. "\n" .. PZ.t("preset_" .. name .. "_desc"))
        py = py + 42
    end

    -- current preset + description
    py = py + 6
    local curName = PZ.t("none")
    if PZ.cfg and PZ.cfg.preset then
        curName = PZ.t("preset_" .. PZ.cfg.preset)
    elseif PZ.cfg and next(PZ.cfg.custom) then
        curName = PZ.t("custom")
    end
    self:drawText(PZ.t("current") .. ": " .. curName, 14, py, C_ACCENT.r, C_ACCENT.g, C_ACCENT.b, 1, small)
    py = py + fh + 6
    if PZ.cfg and PZ.cfg.preset then
        local desc = PZ.t("preset_" .. PZ.cfg.preset .. "_desc")
        local lines = wrapText(desc, small, LEFT_W - 18)
        for i = 1, math.min(#lines, 4) do
            self:drawText(lines[i], 14, py, C_DIM.r, C_DIM.g, C_DIM.b, 1, small)
            py = py + fh + 2
        end
    end

    -- adaptive mode checkbox (experimental)
    local ay = h - BOTTOM_H - 96
    local ady = ay - 26
    local adHover = mx >= 14 and mx <= 14 + LEFT_W - 14 and my >= ady and my <= ady + 22
    local adChecked = PZ.cfg and PZ.cfg.adaptive
    self:drawRect(14, ady + 3, 16, 16, 1, 0.15, 0.17, 0.21)
    self:drawRectBorder(14, ady + 3, 16, 16, 1, 0.4, 0.45, 0.5)
    if adChecked then
        self:drawRect(17, ady + 6, 10, 10, 1, C_ORANGE.r, C_ORANGE.g, C_ORANGE.b)
    end
    local adLabel = PZ.t("adaptive") .. ((PZ.getLang() == "ru") and " [Э]" or " [E]")
    self:drawText(adLabel, 38, ady + 2,
        adHover and 1 or C_ORANGE.r, adHover and 1 or C_ORANGE.g, adHover and 1 or C_ORANGE.b, 1, small)
    self:addRegion(14, ady, LEFT_W - 14, 22, "adaptive", nil,
        PZ.t("adaptive") .. "\n" .. PZ.t("adaptiveDesc") .. "\n" .. PZ.t("expTip"))

    -- auto-apply checkbox
    local aHover = mx >= 14 and mx <= 14 + LEFT_W - 14 and my >= ay and my <= ay + 22
    local checked = PZ.cfg and PZ.cfg.autoApply
    self:drawRect(14, ay + 3, 16, 16, 1, 0.15, 0.17, 0.21)
    self:drawRectBorder(14, ay + 3, 16, 16, 1, 0.4, 0.45, 0.5)
    if checked then
        self:drawRect(17, ay + 6, 10, 10, 1, C_GREEN.r, C_GREEN.g, C_GREEN.b)
    end
    self:drawText(PZ.t("autoApply"), 38, ay + 2, aHover and 1 or C_TEXT.r, aHover and 1 or C_TEXT.g, aHover and 1 or C_TEXT.b, 1, small)
    self:addRegion(14, ay, LEFT_W - 14, 22, "auto")

    -- restore button
    local ry = ay + 30
    local rHover = mx >= 14 and mx <= 14 + LEFT_W - 14 and my >= ry and my <= ry + 28
    self:drawRect(14, ry, LEFT_W - 14, 28, 1, rHover and 0.45 or 0.25, 0.20, 0.12)
    self:drawRectBorder(14, ry, LEFT_W - 14, 28, 0.6, C_ORANGE.r, C_ORANGE.g, C_ORANGE.b)
    self:drawTextCentre(PZ.t("restore"), 14 + (LEFT_W - 14) / 2, ry + 6, 1, 1, 1, 1, small)
    self:addRegion(14, ry, LEFT_W - 14, 28, "restore")

    -- language button
    local ly = ry + 34
    local lHover = mx >= 14 and mx <= 14 + LEFT_W - 14 and my >= ly and my <= ly + 24
    self:drawRect(14, ly, LEFT_W - 14, 24, 1, lHover and 0.25 or 0.14, 0.16, 0.20)
    self:drawTextCentre(PZ.t("language"), 14 + (LEFT_W - 14) / 2, ly + 4, C_TEXT.r, C_TEXT.g, C_TEXT.b, 1, small)
    self:addRegion(14, ly, LEFT_W - 14, 24, "lang")

    -- right column header
    local listW = w - LIST_X - 14
    self:drawText(PZ.t("settings"), LIST_X, 58, C_TEXT.r, C_TEXT.g, C_TEXT.b, 1, medium)
    self:drawText(PZ.t("restartNote") .. "   " .. PZ.t("expNote"), LIST_X + 170, 62, C_ORANGE.r, C_ORANGE.g, C_ORANGE.b, 0.9, small)

    -- settings list (stenciled)
    local viewH = self:listViewH()
    self:drawRect(LIST_X, LIST_Y, listW, viewH, 1, 0.09, 0.10, 0.13)
    self:setStencilRect(LIST_X, LIST_Y, listW, viewH)
    local hoveredTip = nil
    for _, row in ipairs(self.rows) do
        local ry2 = LIST_Y + row.y - self.scroll
        if ry2 + HEADER_H >= LIST_Y and ry2 <= LIST_Y + viewH then
            if row.type == "header" then
                self:drawRect(LIST_X, ry2, listW, HEADER_H - 4, 1, 0.13, 0.16, 0.22)
                self:drawText(PZ.t("group_" .. row.group), LIST_X + 8, ry2 + 5, C_ACCENT.r, C_ACCENT.g, C_ACCENT.b, 1, small)
            else
                local def = row.def
                local avail = PZ.available(def)
                local hover = avail and mx >= LIST_X and mx <= LIST_X + listW and my >= ry2 and my <= ry2 + ROW_H
                    and my >= LIST_Y and my <= LIST_Y + viewH
                if hover then
                    self:drawRect(LIST_X, ry2, listW, ROW_H, 0.25, C_ACCENT.r, C_ACCENT.g, C_ACCENT.b)
                end
                local expMarker = (PZ.getLang() == "ru") and " [Э]" or " [E]"
                local name = PZ.t("s_" .. def.id) .. (def.restart and " *" or "") .. (def.experimental and expMarker or "")
                local tr = avail and C_TEXT.r or 0.35
                local tg = avail and C_TEXT.g or 0.37
                local tb = avail and C_TEXT.b or 0.40
                self:drawText(name, LIST_X + 10, ry2 + 5, tr, tg, tb, 1, small)
                local v = self.vals[def.id]
                local vlabel = avail and PZ.valueLabel(def, v) or PZ.t("unavailable")
                local vw = getTextManager():MeasureStringX(small, vlabel)
                local vx = LIST_X + listW - vw - 34
                local vr, vg, vb = C_GREEN.r, C_GREEN.g, C_GREEN.b
                if not avail then vr, vg, vb = 0.4, 0.42, 0.45 end
                if def.kind == "bool" and avail then
                    if v == 1 then
                        self:drawRect(vx - 22, ry2 + 6, 14, 14, 1, C_GREEN.r, C_GREEN.g, C_GREEN.b)
                    else
                        self:drawRectBorder(vx - 22, ry2 + 6, 14, 14, 1, 0.45, 0.48, 0.52)
                    end
                end
                self:drawText(vlabel, vx, ry2 + 5, vr, vg, vb, 1, small)
                if avail then
                    self:drawText("<", vx - (def.kind == "bool" and 44 or 20), ry2 + 5, C_DIM.r, C_DIM.g, C_DIM.b, 0.9, small)
                    self:drawText(">", LIST_X + listW - 22, ry2 + 5, C_DIM.r, C_DIM.g, C_DIM.b, 0.9, small)
                    local tip = PZ.t("s_" .. def.id) .. "\n" .. PZ.t("t_" .. def.id)
                    if def.restart then tip = tip .. "\n" .. PZ.t("restartTip") end
                    if def.experimental then tip = tip .. "\n" .. PZ.t("expTip") end
                    self:addRegion(LIST_X, ry2, listW, ROW_H, "setting", def.id, tip)
                    if hover then hoveredTip = tip end
                end
            end
        end
    end
    self:clearStencilRect()

    -- scrollbar
    if self:maxScroll() > 0 then
        local trackH = viewH
        local barH = math.max(30, trackH * viewH / self.contentH)
        local barY = LIST_Y + (trackH - barH) * (self.scroll / self:maxScroll())
        self:drawRect(LIST_X + listW + 3, LIST_Y, 6, trackH, 1, 0.12, 0.13, 0.16)
        self:drawRect(LIST_X + listW + 3, barY, 6, barH, 1, 0.35, 0.42, 0.52)
    end

    -- preset hover tooltip takes priority over settings tooltip
    local hr = self:regionAt(mx, my)
    if hr and hr.tip and hr.kind == "preset" then hoveredTip = hr.tip end

    -- bottom info bar
    local by = h - BOTTOM_H
    self:drawRect(0, by, w, BOTTOM_H, 1, 0.08, 0.09, 0.12)
    self:drawRect(0, by, w, 1, 1, 0.22, 0.28, 0.36)
    local tip = hoveredTip or PZ.adaptiveStatusText()
    local lines = wrapText(tip, small, w - 28)
    local ty = by + 8
    for i = 1, math.min(#lines, 4) do
        local isFirst = (i == 1 and hoveredTip ~= nil)
        self:drawText(lines[i], 14, ty,
            isFirst and C_ACCENT.r or C_TEXT.r,
            isFirst and C_ACCENT.g or C_TEXT.g,
            isFirst and C_ACCENT.b or C_TEXT.b, 1, small)
        ty = ty + fh + 2
    end
    self:drawText(PZ.t("scrollHint"), 14, h - fh - 8, C_DIM.r, C_DIM.g, C_DIM.b, 1, small)

    -- status message
    if self.status and os.time() - self.statusTime < 6 then
        local sw = getTextManager():MeasureStringX(small, self.status)
        self:drawRect(w - sw - 28, by - 26, sw + 18, 22, 0.9, 0.10, 0.30, 0.15)
        self:drawText(self.status, w - sw - 19, by - 23, 0.6, 1, 0.7, 1, small)
    end
end

function UI:onMouseWheel(del)
    self.scroll = self.scroll - del * 48
    if self.scroll < 0 then self.scroll = 0 end
    if self.scroll > self:maxScroll() then self.scroll = self:maxScroll() end
    return true
end

function UI:clickRegion(x, y, dir)
    local r = self:regionAt(x, y)
    if not r then return false end
    if r.kind == "close" then
        PZ.closeUI()
    elseif r.kind == "preset" then
        local _, restart = PZ.applyPreset(r.id)
        self:refreshVals()
        local msg = PZ.t("appliedPreset") .. ": " .. PZ.t("preset_" .. r.id)
        if restart then msg = msg .. " | " .. PZ.t("restartTip") end
        self:setStatus(msg)
    elseif r.kind == "auto" then
        PZ.ensureLoaded()
        PZ.cfg.autoApply = not PZ.cfg.autoApply
        PZ.saveConfig()
        self:setStatus(PZ.t("saved"))
    elseif r.kind == "adaptive" then
        PZ.ensureLoaded()
        PZ.cfg.adaptive = not PZ.cfg.adaptive
        if not PZ.cfg.adaptive then PZ.adaptiveReset() end
        PZ.saveConfig()
        self:refreshVals()
        self:setStatus(PZ.t("saved"))
    elseif r.kind == "restore" then
        PZ.restoreOriginals()
        self:refreshVals()
        self:setStatus(PZ.t("restored"))
    elseif r.kind == "lang" then
        PZ.ensureLoaded()
        PZ.cfg.lang = (PZ.getLang() == "ru") and "en" or "ru"
        PZ.saveConfig()
    elseif r.kind == "setting" then
        local def = PZ.settingsById[r.id]
        local cur = self.vals[r.id]
        local nv = PZ.cycleValue(def, cur, dir)
        local ok, restart = PZ.setCustom(r.id, nv)
        if ok then
            self:refreshVals()
            self:setStatus(restart and PZ.t("restartTip") or PZ.t("saved"))
        end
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
    PZ.ensureLoaded()
    PZ.snapshotOriginals()
    local sw = getCore():getScreenWidth()
    local sh = getCore():getScreenHeight()
    local w, h = 860, 620
    if w > sw - 20 then w = sw - 20 end
    if h > sh - 20 then h = sh - 20 end
    if not PZ.ui then
        PZ.ui = UI:new(math.floor((sw - w) / 2), math.floor((sh - h) / 2), w, h)
        PZ.ui:initialise()
    end
    PZ.ui:refreshVals()
    PZ.ui:setVisible(true)
    PZ.ui:addToUIManager()
    if PZ.ui.bringToTop then PZ.ui:bringToTop() end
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
