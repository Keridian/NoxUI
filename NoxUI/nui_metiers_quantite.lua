if NUI_CLIENT_BLOQUE or not (NoxUI and NoxUI.IS_FOREVER) then return end

local page, input
local recipeID, wanted, generation, retryPending = nil, nil, 0, false

local function Recipe()
    local form = page and page.SchematicForm
    local info = form and form.GetRecipeInfo and form:GetRecipeInfo()
    return type(info) == "table" and info.recipeID or nil
end

local function Clear()
    recipeID, wanted, retryPending = nil, nil, false
    generation = generation + 1
end

local function PlayerBusy()
    if InCombatLockdown and InCombatLockdown() then return true end
    if UnitCastingInfo and UnitCastingInfo("player") then return true end
    if UnitChannelInfo and UnitChannelInfo("player") then return true end
    local api = C_TradeSkillUI and C_TradeSkillUI.GetRemainingRecasts
    if api then
        local ok, count = pcall(api)
        if not ok or type(count) ~= "number" or count > 0 then return true end
    end
    return false
end

local function Remember()
    if not (page and page:IsVisible() and input and input.GetValue) then return end
    local id, value = Recipe(), input:GetValue()
    if not id or type(value) ~= "number" or value < 1 then return end
    recipeID, wanted, retryPending = id, math.floor(value), false
    generation = generation + 1
end

local function SameRecipe()
    return page and page:IsVisible() and wanted and recipeID and Recipe() == recipeID
end

local function AfterSetup(_, _, maxCount)
    if not SameRecipe() or PlayerBusy() or type(maxCount) ~= "number" then return end
    if maxCount > 0 then
        retryPending = false
        local target = math.min(wanted, math.floor(maxCount))
        wanted = target
        if target >= 1 and input:GetValue() ~= target then input:SetValue(target) end
    elseif not retryPending and C_Timer and C_Timer.After and page.ValidateControls then
        retryPending = true
        local version = generation
        C_Timer.After(0, function()
            if version == generation and SameRecipe() and not PlayerBusy() then
                page:ValidateControls()
            end
        end)
    end
end

local function Install()
    if page then return end
    local candidate = _G.ProfessionsFrame and _G.ProfessionsFrame.CraftingPage
    local box = candidate and candidate.CreateMultipleInputBox
    if not (candidate and candidate.SetupMultipleInputBox and candidate.SelectRecipe
        and candidate.Create and candidate.CreateAll and candidate.HookScript
        and box and box.GetValue and box.SetValue and box.HookScript
        and box.Increment and box.Decrement) then return end
    page, input = candidate, box
    hooksecurefunc(input, "Increment", Remember)
    hooksecurefunc(input, "Decrement", Remember)
    input:HookScript("OnTextChanged", function(_, userInput)
        if userInput then Remember() end
    end)
    hooksecurefunc(page, "SetupMultipleInputBox", AfterSetup)
    hooksecurefunc(page, "SelectRecipe", function()
        if wanted and Recipe() ~= recipeID then Clear() end
    end)
    hooksecurefunc(page, "Create", Clear)
    hooksecurefunc(page, "CreateAll", Clear)
    page:HookScript("OnHide", Clear)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self)
    Install()
    if page then self:UnregisterAllEvents() end
end)
