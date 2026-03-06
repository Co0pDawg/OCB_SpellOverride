-- ============================================================
--  OCB Spell Override — Options sub-panel
--
--  Registers a child panel under "Opulent Casting Bars" in the
--  WoW Settings screen. Only runs if this module is loaded.
-- ============================================================

-- ============================================================
--  LOCAL HELPERS
-- ============================================================
local function MakeSectionLabel(parent, text, yOff)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    fs:SetPoint("TOPLEFT", 14, yOff) ; fs:SetText(text) ; return fs
end

local _ddN = 0
local function MakeDropdown(parent, options, currentKey, xOff, yOff, width, onChange)
    _ddN = _ddN + 1
    local function GetLabel(k)
        for _, o in ipairs(options) do if o.key == k then return o.label end end
        return k
    end
    local dd = CreateFrame("Frame", "OCBSODrop".._ddN, parent, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", xOff - 16, yOff + 4)  -- UIDropDownMenu has 16px internal left padding
    UIDropDownMenu_SetWidth(dd, width)
    UIDropDownMenu_SetText(dd, GetLabel(currentKey))
    UIDropDownMenu_Initialize(dd, function(self, level)
        for _, opt in ipairs(options) do
            local info = UIDropDownMenu_CreateInfo()
            info.text    = opt.label
            info.value   = opt.key
            info.checked = (UIDropDownMenu_GetSelectedValue(dd) == opt.key)
            info.func    = function(btn)
                UIDropDownMenu_SetSelectedValue(dd, btn.value)
                UIDropDownMenu_SetText(dd, btn:GetText())
                onChange(btn.value)
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    UIDropDownMenu_SetSelectedValue(dd, currentKey)
    return dd
end

-- ============================================================
--  BUILD PANEL
-- ============================================================
local function BuildPanel()
    if not (SCB and SCB.Options and SCB.Options.category) then return end

    local panel = CreateFrame("Frame")
    panel.name = "Spell Overrides"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("OCB - Spell Overrides")

    local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetText("Force a specific school colour for any spell ID")

    local yOf = -60

    local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", 20, yOf)
    hint:SetText("Overrides are checked first, before all Blizzard API school detection.")
    yOf = yOf - 28

    -- ---- Spell ID input ----
    local idLbl = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    idLbl:SetPoint("TOPLEFT", 20, yOf) ; idLbl:SetText("Spell ID :") ; yOf = yOf - 20
    local idBox = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    idBox:SetPoint("TOPLEFT", 20, yOf) ; idBox:SetSize(120, 20)
    idBox:SetAutoFocus(false) ; idBox:SetNumeric(true) ; idBox:SetMaxLetters(8)

    local idFoundLbl = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    idFoundLbl:SetPoint("LEFT", idBox, "RIGHT", 8, 0)
    idFoundLbl:SetText("")
    idBox:SetScript("OnTextChanged", function(self)
        local sid = tonumber(self:GetText())
        if sid and C_Spell and C_Spell.GetSpellInfo then
            local info = C_Spell.GetSpellInfo(sid)
            idFoundLbl:SetText(info and ("|cff00ff00" .. info.name .. "|r") or "|cffff4444Not found|r")
        else
            idFoundLbl:SetText("")
        end
    end)
    yOf = yOf - 28

    -- ---- School dropdown (populated from SCB.Schools.data) ----
    local schLbl = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    schLbl:SetPoint("TOPLEFT", 20, yOf) ; schLbl:SetText("School :") ; yOf = yOf - 20
    local schoolOpts = {}
    if SCB and SCB.Schools and SCB.Schools.data then
        local keys = {}
        for k in pairs(SCB.Schools.data) do keys[#keys+1] = k end
        table.sort(keys)
        for _, k in ipairs(keys) do
            schoolOpts[#schoolOpts+1] = { key=k, label=k:sub(1,1):upper()..k:sub(2) }
        end
    end
    local schKey = (schoolOpts[1] and schoolOpts[1].key) or "arcane"
    local schDrop = MakeDropdown(panel, schoolOpts, schKey, 20, yOf, 200, function(k) schKey = k end)
    panel.schDrop = schDrop ; yOf = yOf - 32

    local addBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    addBtn:SetSize(120, 24) ; addBtn:SetPoint("TOPLEFT", 20, yOf)
    addBtn:SetText("Add / Update") ; yOf = yOf - 32

    MakeSectionLabel(panel, "-- Current Overrides --", yOf) ; yOf = yOf - 22

    local scrollFrame = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 14, yOf)
    scrollFrame:SetSize(430, 220)
    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(400, 1) ; scrollFrame:SetScrollChild(scrollChild)

    local rowFrames = {}
    local function RefreshSOList()
        for _, row in ipairs(rowFrames) do row:Hide() end
        rowFrames = {}
        local ry = 0
        for spellID, school in pairs(OCBSpellOverridesDB) do
            local row = CreateFrame("Frame", nil, scrollChild)
            row:SetSize(380, 22) ; row:SetPoint("TOPLEFT", 0, -ry)
            local txt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            txt:SetPoint("LEFT", 4, 0)
            local spellName = ""
            if C_Spell and C_Spell.GetSpellInfo then
                local info = C_Spell.GetSpellInfo(tonumber(spellID))
                if info then spellName = " - "..info.name end
            end
            txt:SetText(string.format("ID %d%s  ->  %s",
                tonumber(spellID), spellName,
                school:sub(1,1):upper()..school:sub(2)))
            local remBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            remBtn:SetSize(70, 18) ; remBtn:SetPoint("RIGHT", row, "RIGHT", -6, 0)
            remBtn:SetText("Remove")
            local sid = spellID
            remBtn:SetScript("OnClick", function()
                OCBSpellOverrides.Remove(sid)
                RefreshSOList()
            end)
            rowFrames[#rowFrames+1] = row
            ry = ry + 24
        end
        scrollChild:SetHeight(math.max(ry, 22))
    end

    addBtn:SetScript("OnClick", function()
        local sid = tonumber(idBox:GetText())
        if not sid then return end
        local ok, err = OCBSpellOverrides.Set(sid, schKey)
        if not ok then
            print("|cff00CCFFOpulent Casting Bars|r - Error: "..tostring(err))
            return
        end
        idBox:SetText("") ; idFoundLbl:SetText("") ; RefreshSOList()
    end)

    panel:SetScript("OnShow", function() RefreshSOList() end)
    RefreshSOList()

    -- ---- Register as sub-panel under the main OCB category ----
    if Settings and Settings.RegisterCanvasLayoutSubcategory then
        local subcat = Settings.RegisterCanvasLayoutSubcategory(
            SCB.Options.category, panel, panel.name)
        Settings.RegisterAddOnCategory(subcat)
        SCB.Options.spellOverrideCategory = subcat
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

-- ============================================================
--  INIT
-- ============================================================
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        BuildPanel()
    end
end)
