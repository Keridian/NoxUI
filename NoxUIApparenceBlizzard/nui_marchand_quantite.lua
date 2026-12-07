if NUI_CLIENT_BLOQUE or not (NoxUI and NoxUI.IS_FOREVER) then return end

local edit, frame, savedAlpha, syncing

local function MerchantOwner(owner)
    local merchant = _G.MerchantFrame
    if not merchant or not merchant:IsShown() then return false end
    for _ = 1, 24 do
        if owner == merchant then return true end
        if not owner or not owner.GetParent then return false end
        owner = owner:GetParent()
    end
    return false
end

local function CanEdit()
    return frame and frame:IsShown() and MerchantOwner(frame.owner)
        and not (NoxUI.PadGamepadUI and NoxUI.PadGamepadUI())
        and type(frame.minSplit) == "number" and type(frame.maxStack) == "number"
        and frame.minSplit > 0 and frame.maxStack >= frame.minSplit
        and type(frame.UpdateStackText) == "function"
end

local function AllowedQuantity(value)
    local step = frame.minSplit
    local top = math.floor(frame.maxStack / step) * step
    return math.max(step, math.min(top, math.floor(value / step) * step))
end

local function SetQuantity(value)
    if not CanEdit() or not value then return end
    value = AllowedQuantity(value)
    frame.split = value
    frame.typing = 0
    frame:UpdateStackText()
    if frame.LeftButton then frame.LeftButton:SetEnabled(value > frame.minSplit) end
    if frame.RightButton then frame.RightButton:SetEnabled(value + frame.minSplit <= frame.maxStack) end
end

local function DisplayQuantity(force)
    if not edit then return end
    if not CanEdit() then
        edit:Hide()
        if savedAlpha ~= nil and frame.StackSplitText then frame.StackSplitText:SetAlpha(savedAlpha) end
        savedAlpha = nil
        return
    end
    if savedAlpha == nil then savedAlpha = frame.StackSplitText:GetAlpha() end
    frame.StackSplitText:SetAlpha(0)
    edit:Show()
    if force or not edit:HasFocus() then
        syncing = true
        edit:SetText(tostring(frame.split or frame.minSplit))
        syncing = false
    end
end

local function CreateInput()
    edit = CreateFrame("EditBox", nil, frame)
    edit:SetSize(72, 20)
    edit:SetPoint("CENTER", frame.StackSplitText, "CENTER")
    edit:SetAutoFocus(false)
    edit:SetNumeric(true)
    edit:SetMaxLetters(7)
    edit:SetFontObject("GameFontHighlight")
    edit:SetJustifyH("CENTER")
    edit:SetTextInsets(3, 3, 0, 0)
    edit:SetScript("OnTextChanged", function(self, userInput)
        if syncing or not userInput or not CanEdit() then return end
        local text = self:GetText()
        if text ~= "" then SetQuantity(tonumber(text)) end
    end)
    edit:SetScript("OnEditFocusLost", function()
        if CanEdit() then DisplayQuantity(true) end
    end)
    edit:SetScript("OnEnterPressed", function(self)
        if not CanEdit() then return end
        local raw = tonumber(self:GetText())
        if not raw then DisplayQuantity(true); return end
        local allowed = AllowedQuantity(raw)
        SetQuantity(allowed)
        if raw ~= allowed then DisplayQuantity(true); return end
        self:ClearFocus()
        if type(StackSplitOkayButton_OnClick) == "function" then StackSplitOkayButton_OnClick() end
    end)
    edit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        if type(StackSplitCancelButton_OnClick) == "function" then StackSplitCancelButton_OnClick() end
    end)
    edit:Hide()
end

local function Install()
    if frame then return end
    local candidate = _G.StackSplitFrame
    if not candidate or not candidate.StackSplitText or not candidate.OpenStackSplitFrame
        or not candidate.UpdateStackText then return end
    frame = candidate
    CreateInput()
    hooksecurefunc(frame, "OpenStackSplitFrame", function() DisplayQuantity(true) end)
    hooksecurefunc(frame, "UpdateStackText", function() DisplayQuantity(false) end)
    frame:HookScript("OnHide", function()
        edit:ClearFocus()
        edit:Hide()
        if savedAlpha ~= nil then frame.StackSplitText:SetAlpha(savedAlpha) end
        savedAlpha = nil
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self)
    Install()
    if frame then self:UnregisterAllEvents() end
end)
