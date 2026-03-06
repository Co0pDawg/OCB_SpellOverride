-- ============================================================
--  OCB Spell Overrides — OCB_SpellOverrides.lua
--
--  Lets users force a specific school theme for any spell ID.
--  On login, injects user overrides into SCB.Schools.spellTable
--  which is checked FIRST (before all Blizzard API methods) in
--  SCB.Schools:DetectFromSpell(), so overrides always win.
--
--  Stored in OCBSpellOverridesDB as { [spellID] = "school" }.
--  (SCB is OpulentCastingBars' internal namespace.)
-- ============================================================

OCBSpellOverridesDB = OCBSpellOverridesDB or {}
OCBSpellOverrides   = {}

-- ============================================================
--  INJECT — writes every saved override into SCB's manual table.
--  Called at login and live whenever the user adds/removes rows.
-- ============================================================
local function ApplyOverrides()
    if not (SCB and SCB.Schools and SCB.Schools.spellTable) then return end
    for spellID, school in pairs(OCBSpellOverridesDB) do
        local id = tonumber(spellID)
        if id and SCB.Schools.data[school] then
            SCB.Schools.spellTable[id] = school
        end
    end
end

-- ============================================================
--  PUBLIC API  (used by the Options panel)
-- ============================================================

-- Remove a single override from both the DB and the live table.
function OCBSpellOverrides.Remove(spellID)
    spellID = tonumber(spellID)
    if not spellID then return end
    OCBSpellOverridesDB[spellID] = nil
    if SCB and SCB.Schools and SCB.Schools.spellTable then
        -- Nil it out so the next cast falls back to API detection.
        SCB.Schools.spellTable[spellID] = nil
    end
    -- Keep the active profile snapshot in sync so Init() doesn't undo this.
    if SCB and SCB.Profiles and SCB.Profiles.SaveCurrent then
        SCB.Profiles:SaveCurrent()
    end
end

-- Add or update a single override; takes effect immediately.
-- Returns true on success, or false + error string on failure.
function OCBSpellOverrides.Set(spellID, school)
    spellID = tonumber(spellID)
    if not spellID then
        return false, "Invalid spell ID"
    end
    if not (SCB and SCB.Schools and SCB.Schools.data[school]) then
        return false, "Unknown school: " .. tostring(school)
    end
    OCBSpellOverridesDB[spellID] = school
    if SCB and SCB.Schools and SCB.Schools.spellTable then
        SCB.Schools.spellTable[spellID] = school
    end
    -- Keep the active profile snapshot in sync so Init() doesn't undo this.
    if SCB and SCB.Profiles and SCB.Profiles.SaveCurrent then
        SCB.Profiles:SaveCurrent()
    end
    return true
end

function OCBSpellOverrides.Count()
    local n = 0
    for _ in pairs(OCBSpellOverridesDB) do n = n + 1 end
    return n
end

-- ============================================================
--  INIT
-- ============================================================
local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        ApplyOverrides()
        print("|cff00CCFFOpulent Casting Bars|r — Spell Overrides loaded ("
              .. OCBSpellOverrides.Count() .. " override(s))")
    end
end)
