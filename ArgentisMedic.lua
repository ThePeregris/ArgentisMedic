-- [[ Argentis |cffff0000Medic|r ]]
-- Author:  ThePeregris
-- Version: 2.0 (WoW:Forever - Reescrita: 1 aba Geral + 3 abas Shortcut)
-- Target:  WoW:Forever (1.12 / LUA 5.0)
-- Requires: Argentis Core v2.0+

Argentis = Argentis or {}
Argentis.Medic = {}

local Medic = Argentis.Medic
local Core = Argentis.Core
local UI = Argentis.UI

-- ==========================================
-- [0] LISTAS DE PRIORIDADE
-- ==========================================
local HealItems = {
    "Major Healing Potion", "Superior Healing Potion", "Greater Healing Potion",
    "Healing Potion", "Lesser Healing Potion", "Minor Healing Potion",
    "Major Healthstone", "Greater Healthstone", "Healthstone",
    "Lesser Healthstone", "Minor Healthstone"
}

local ManaItems = {
    "Major Mana Potion", "Superior Mana Potion", "Greater Mana Potion",
    "Mana Potion", "Lesser Mana Potion", "Minor Mana Potion",
    "Major Mana Citrine", "Mana Citrine"
}

local BandageItems = {
    "Heavy Runecloth Bandage", "Runecloth Bandage", "Heavy Mageweave Bandage",
    "Mageweave Bandage", "Heavy Silk Bandage", "Silk Bandage",
    "Heavy Wool Bandage", "Wool Bandage", "Linen Bandage"
}

-- ==========================================
-- [1] HELPERS DE BAG
-- ==========================================
local function Medic_UseItemByName(name)
    for bag = 0, 4 do
        local slots = GetContainerNumSlots(bag)
        for slot = 1, slots do
            local link = GetContainerItemLink(bag, slot)
            if link and string.find(link, name) then
                local start, duration, enabled = GetContainerItemCooldown(bag, slot)
                if start == 0 and enabled == 1 then
                    UseContainerItem(bag, slot)
                    return true
                end
            end
        end
    end
    return false
end

local function Medic_UseFromList(list)
    for i = 1, table.getn(list) do
        if Medic_UseItemByName(list[i]) then return true end
    end
    return false
end

local function Medic_UseFoodBySubtype()
    for bag = 0, 4 do
        local slots = GetContainerNumSlots(bag)
        for slot = 1, slots do
            local link = GetContainerItemLink(bag, slot)
            if link then
                local _, _, _, _, _, _, itemSubType = GetItemInfo(link)
                if itemSubType == "Food & Drink" then
                    local start, duration, enabled = GetContainerItemCooldown(bag, slot)
                    if start == 0 and enabled == 1 then
                        UseContainerItem(bag, slot)
                        return true
                    end
                end
            end
        end
    end
    return false
end

-- ==========================================
-- [2] MONITOR PASSIVO (avisos em combate)
-- ==========================================
local HealAlert = UI.CreatePersistentAlert("|cffff2020Heal baixo - ative /agmed1!|r", 0, -100)
local ManaAlert = UI.CreatePersistentAlert("|cff3399ffMana baixa - ative /agmed2!|r", 0, -124)

local monitorFrame = CreateFrame("Frame")
monitorFrame:SetScript("OnUpdate", function()
    if not ArgentisMedDB or not ArgentisMedDB.Enabled or not UnitAffectingCombat("player") then
        HealAlert:Hide()
        ManaAlert:Hide()
        return
    end

    local db = ArgentisMedDB

    if db.Heal.Enabled then
        local hp = Core.GetHealthPct("player")
        if hp <= db.Heal.Threshold then HealAlert:Show() else HealAlert:Hide() end
    else
        HealAlert:Hide()
    end

    if db.Mana.Enabled then
        local isManaUser = true
        if UnitPowerType then
            isManaUser = (UnitPowerType("player") == 0)
        end
        if isManaUser then
            local mp = Core.GetManaPct("player")
            if mp <= db.Mana.Threshold then ManaAlert:Show() else ManaAlert:Hide() end
        else
            ManaAlert:Hide()
        end
    else
        ManaAlert:Hide()
    end
end)

-- ==========================================
-- [3] ATALHOS (uso real de item ao pressionar)
-- ==========================================
function Medic.Shortcut1_Heal()
    local db = ArgentisMedDB
    if not db.Enabled then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Módulo desativado (ver /ag medic).")
        return
    end
    if not db.Heal.Enabled then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Atalho Heal desativado (ver /ag medic).")
        return
    end

    local hp = Core.GetHealthPct("player")
    if hp > db.Heal.Threshold then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[Medic]|r HP em " .. math.floor(hp) .. "%, acima do limite (" .. db.Heal.Threshold .. "%). Nada a fazer.")
        return
    end

    if not Medic_UseFromList(HealItems) then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Nenhuma poção/pedra de cura encontrada na bag!")
    end
end

function Medic.Shortcut2_Mana()
    local db = ArgentisMedDB
    if not db.Enabled then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Módulo desativado (ver /ag medic).")
        return
    end
    if not db.Mana.Enabled then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Atalho Mana desativado (ver /ag medic).")
        return
    end

    local mp = Core.GetManaPct("player")
    if mp > db.Mana.Threshold then
        DEFAULT_CHAT_FRAME:AddMessage("|cff3399ff[Medic]|r Mana em " .. math.floor(mp) .. "%, acima do limite (" .. db.Mana.Threshold .. "%). Nada a fazer.")
        return
    end

    if not Medic_UseFromList(ManaItems) then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Nenhuma poção de mana encontrada na bag!")
    end
end

function Medic.Shortcut3_PostCombat()
    local db = ArgentisMedDB
    if not db.Enabled then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Módulo desativado (ver /ag medic).")
        return
    end
    if not db.Post.Enabled then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Atalho Recovery desativado (ver /ag medic).")
        return
    end

    if UnitAffectingCombat("player") then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Não é possível usar em combate.")
        return
    end

    local hp = Core.GetHealthPct("player")
    if hp > db.Post.Threshold then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[Medic]|r HP em " .. math.floor(hp) .. "%, acima do limite (" .. db.Post.Threshold .. "%). Recovery não necessário.")
        return
    end

    if not db.Post.UseBandage and not db.Post.UseFood then
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Bandagem e Comida estão desativadas (ver /ag medic).")
        return
    end

    if db.Post.UseBandage then
        local blocked = false
        local i = 1
        while true do
            local debuff = UnitDebuff("player", i)
            if not debuff then break end
            if string.find(debuff, "Bandage") then blocked = true; break end
            i = i + 1
        end

        if blocked then
            DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Bloqueado: debuff de bandagem ativo.")
        else
            if Medic_UseFromList(BandageItems) then return end
            DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Nenhuma bandagem encontrada na bag!")
        end
    end

    if db.Post.UseFood then
        if not Medic_UseFoodBySubtype() then
            DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Medic]|r Nenhuma comida encontrada na bag!")
        end
    end
end

SLASH_AGMEDH1 = "/agmed1"; SlashCmdList["AGMEDH"] = Medic.Shortcut1_Heal
SLASH_AGMEDM1 = "/agmed2"; SlashCmdList["AGMEDM"] = Medic.Shortcut2_Mana
SLASH_AGMEDP1 = "/agmed3"; SlashCmdList["AGMEDP"] = Medic.Shortcut3_PostCombat

-- ==========================================
-- [3.1] BOTÃO ÚNICO (SMART BUTTON)
-- ==========================================
function Medic.SmartButton()
    if IsAltKeyDown() then
        Medic.Shortcut2_Mana()
        return
    end

    if UnitAffectingCombat("player") then
        Medic.Shortcut1_Heal()
    else
        Medic.Shortcut3_PostCombat()
    end
end

SLASH_AGMEDBTN1 = "/agmed"; SlashCmdList["AGMEDBTN"] = Medic.SmartButton

-- ==========================================
-- [4] PAINEL DE CONFIGURAÇÃO ("/ag medic")
-- ==========================================
-- Estrutura: 1 aba Geral + 3 abas Shortcut (Heal, Mana, Recovery)

local function CreateThresholdField(parent, label, x, y, getValue, setValue)
    local text = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    text:SetText(label)

    local edit = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    edit:SetWidth(40)
    edit:SetHeight(20)
    edit:SetPoint("LEFT", text, "RIGHT", 12, 0)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(3)
    edit:SetText(tostring(getValue()))

    edit:SetScript("OnTextChanged", function()
        local raw = this:GetText()
        local filtered = string.gsub(raw, "%D", "")
        if filtered ~= raw then this:SetText(filtered) end
    end)

    edit:SetScript("OnEnterPressed", function()
        local val = tonumber(this:GetText())
        if val then
            if val < 1 then val = 1 end
            if val > 100 then val = 100 end
            setValue(val)
            this:SetText(tostring(val))
        end
        this:ClearFocus()
    end)
    edit:SetScript("OnEscapePressed", function() this:ClearFocus() end)

    return edit
end

local function BuildGeneralTab(content, db)
    UI.CreateToggle(content, "ArgentisMedic_EnabledCheck", "Módulo Ativo", 4, -4,
        function() return db.Enabled end,
        function(v) db.Enabled = v end)

    local info = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    info:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -30)
    info:SetWidth(380)
    info:SetJustifyH("LEFT")
    info:SetText(
        "|cffffcc00Heal (Atalho 1)|r\n" ..
        "Avisa o jogador quando a HP estiver abaixo do nível configurado.\n" ..
        "Comando (macro): |cffffffff/agmed1|r\n" ..
        "Utiliza Poções de Cura / Healthstones quando pressionado.\n\n" ..

        "|cffffcc00Mana (Atalho 2)|r\n" ..
        "Avisa o jogador quando a Mana estiver abaixo do nível configurado.\n" ..
        "Comando (macro): |cffffffff/agmed2|r\n" ..
        "Utiliza Poções de Mana quando pressionado.\n\n" ..

        "|cffffcc00Recovery (Atalho 3)|r\n" ..
        "Executa fora de combate, se a HP estiver abaixo do nível configurado.\n" ..
        "Comando (macro): |cffffffff/agmed3|r\n" ..
        "Utiliza Bandagem e/ou Comida (conforme configurado) quando pressionado.\n\n" ..

        "|cffffcc00Botão Único (opcional)|r\n" ..
        "Comando (macro): |cffffffff/agmed|r\n" ..
        "ALT = Mana | Em combate = Heal | Fora de combate = Recovery."
    )
end

local function BuildShortcut1Tab(content, db)
    -- Atalho 1: Heal
    UI.CreateToggle(content, "ArgentisMedic_HealEnabledCheck", "Ativo", 4, -4,
        function() return db.Heal.Enabled end,
        function(v) db.Heal.Enabled = v end)

    CreateThresholdField(content, "Avisar/Usar se HP <= (%)", 4, -34,
        function() return db.Heal.Threshold end,
        function(v) db.Heal.Threshold = v end)

    local info = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    info:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -60)
    info:SetWidth(380)
    info:SetJustifyH("LEFT")
    info:SetText(
        "|cffffcc00Atalho 1 - Heal|r\n\n" ..
        "Itens utilizados (por prioridade):\n" ..
        "Major Healing Potion > Superior > Greater > Healing > Lesser > Minor\n" ..
        "Major Healthstone > Greater > Healthstone > Lesser > Minor\n\n" ..
        "Comando: |cffffffff/agmed1|r\n" ..
        "Aviso na tela quando HP <= threshold (em combate)."
    )
end

local function BuildShortcut2Tab(content, db)
    -- Atalho 2: Mana
    UI.CreateToggle(content, "ArgentisMedic_ManaEnabledCheck", "Ativo", 4, -4,
        function() return db.Mana.Enabled end,
        function(v) db.Mana.Enabled = v end)

    CreateThresholdField(content, "Avisar/Usar se Mana <= (%)", 4, -34,
        function() return db.Mana.Threshold end,
        function(v) db.Mana.Threshold = v end)

    local info = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    info:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -60)
    info:SetWidth(380)
    info:SetJustifyH("LEFT")
    info:SetText(
        "|cffffcc00Atalho 2 - Mana|r\n\n" ..
        "Itens utilizados (por prioridade):\n" ..
        "Major Mana Potion > Superior > Greater > Mana > Lesser > Minor\n" ..
        "Major Mana Citrine > Mana Citrine\n\n" ..
        "Comando: |cffffffff/agmed2|r\n" ..
        "Aviso na tela quando Mana <= threshold (em combate).\n" ..
        "Só funciona para classes que usam Mana."
    )
end

local function BuildShortcut3Tab(content, db)
    -- Atalho 3: Recovery (pós-combate)
    UI.CreateToggle(content, "ArgentisMedic_PostEnabledCheck", "Ativo", 4, -4,
        function() return db.Post.Enabled end,
        function(v) db.Post.Enabled = v end)

    CreateThresholdField(content, "Só executa se HP <= (%)", 4, -34,
        function() return db.Post.Threshold end,
        function(v) db.Post.Threshold = v end)

    UI.CreateToggle(content, "ArgentisMedic_PostBandageCheck", "Usar Bandagem", 4, -64,
        function() return db.Post.UseBandage end,
        function(v) db.Post.UseBandage = v end)

    UI.CreateToggle(content, "ArgentisMedic_PostFoodCheck", "Usar Comida", 4, -88,
        function() return db.Post.UseFood end,
        function(v) db.Post.UseFood = v end)

    local info = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    info:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -112)
    info:SetWidth(380)
    info:SetJustifyH("LEFT")
    info:SetText(
        "|cffffcc00Atalho 3 - Recovery (Pós-Combate)|r\n\n" ..
        "Itens de bandagem (por prioridade):\n" ..
        "Heavy Runecloth > Runecloth > Heavy Mageweave > Mageweave\n" ..
        "Heavy Silk > Silk > Heavy Wool > Wool > Linen\n\n" ..
        "Comida: detectada automaticamente pelo subtipo 'Food & Drink'.\n\n" ..
        "Comando: |cffffffff/agmed3|r\n" ..
        "Só funciona FORA de combate.\n" ..
        "Verifica debuff de bandagem antes de usar."
    )
end

local medicPanel = nil
local function ToggleMedicPanel()
    if not medicPanel then
        medicPanel = UI.CreatePanel("Argentis Medic", ArgentisMedDB, {
            { title = "Geral",     build = BuildGeneralTab },
            { title = "Shortcut 1", build = BuildShortcut1Tab },
            { title = "Shortcut 2", build = BuildShortcut2Tab },
            { title = "Shortcut 3", build = BuildShortcut3Tab }
        })
    end
    UI.TogglePanel(medicPanel)
end

-- ==========================================
-- [5] INIT
-- ==========================================
local loadFrame = CreateFrame("Frame")
loadFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
loadFrame:SetScript("OnEvent", function()
    if not ArgentisMedDB then ArgentisMedDB = {} end
    Core.ApplyDefaults(ArgentisMedDB, {
        Enabled = true,
        Heal = { Enabled = true, Threshold = 50 },
        Mana = { Enabled = true, Threshold = 30 },
        Post = { Enabled = true, Threshold = 90, UseBandage = true, UseFood = true }
    })

    Core.RegisterPanelCommand("medic", ToggleMedicPanel)
    Core.RegisterModuleCommand("ArgentisMedic", "/ag medic")

    DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Argentis Medic]|r v2.0 Loaded.")
    DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[Argentis Medic]|r Configuração: |cffffffff/ag medic|r")
end)