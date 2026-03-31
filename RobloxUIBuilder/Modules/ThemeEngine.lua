-- ThemeEngine.lua
-- Theme presets, custom overrides, and bulk operations

local ThemeEngine = {}
ThemeEngine.__index = ThemeEngine

local PRESETS = {
    Dark = {
        PrimaryColor = Color3.fromRGB(45, 45, 45),
        SecondaryColor = Color3.fromRGB(35, 35, 35),
        AccentColor = Color3.fromRGB(0, 170, 255),
        BackgroundColor = Color3.fromRGB(25, 25, 25),
        TextColor = Color3.fromRGB(230, 230, 230),
        Font = Enum.Font.Gotham,
        CornerRadius = UDim.new(0, 8),
        Transparency = 0,
        StrokeColor = Color3.fromRGB(60, 60, 60),
        StrokeThickness = 1,
    },
    Light = {
        PrimaryColor = Color3.fromRGB(240, 240, 240),
        SecondaryColor = Color3.fromRGB(220, 220, 220),
        AccentColor = Color3.fromRGB(0, 120, 215),
        BackgroundColor = Color3.fromRGB(255, 255, 255),
        TextColor = Color3.fromRGB(30, 30, 30),
        Font = Enum.Font.Gotham,
        CornerRadius = UDim.new(0, 8),
        Transparency = 0,
        StrokeColor = Color3.fromRGB(200, 200, 200),
        StrokeThickness = 1,
    },
    SciFi = {
        PrimaryColor = Color3.fromRGB(15, 25, 40),
        SecondaryColor = Color3.fromRGB(10, 18, 30),
        AccentColor = Color3.fromRGB(0, 255, 200),
        BackgroundColor = Color3.fromRGB(5, 10, 20),
        TextColor = Color3.fromRGB(0, 255, 200),
        Font = Enum.Font.Code,
        CornerRadius = UDim.new(0, 4),
        Transparency = 0.1,
        StrokeColor = Color3.fromRGB(0, 255, 200),
        StrokeThickness = 1,
    },
    Fantasy = {
        PrimaryColor = Color3.fromRGB(60, 40, 30),
        SecondaryColor = Color3.fromRGB(45, 30, 20),
        AccentColor = Color3.fromRGB(218, 165, 32),
        BackgroundColor = Color3.fromRGB(35, 22, 15),
        TextColor = Color3.fromRGB(240, 220, 180),
        Font = Enum.Font.Antique,
        CornerRadius = UDim.new(0, 12),
        Transparency = 0,
        StrokeColor = Color3.fromRGB(218, 165, 32),
        StrokeThickness = 2,
    },
    Minimal = {
        PrimaryColor = Color3.fromRGB(250, 250, 250),
        SecondaryColor = Color3.fromRGB(245, 245, 245),
        AccentColor = Color3.fromRGB(30, 30, 30),
        BackgroundColor = Color3.fromRGB(255, 255, 255),
        TextColor = Color3.fromRGB(50, 50, 50),
        Font = Enum.Font.GothamMedium,
        CornerRadius = UDim.new(0, 6),
        Transparency = 0,
        StrokeColor = Color3.fromRGB(230, 230, 230),
        StrokeThickness = 1,
    },
    Neon = {
        PrimaryColor = Color3.fromRGB(20, 20, 20),
        SecondaryColor = Color3.fromRGB(15, 15, 15),
        AccentColor = Color3.fromRGB(255, 0, 255),
        BackgroundColor = Color3.fromRGB(10, 10, 10),
        TextColor = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold,
        CornerRadius = UDim.new(0, 10),
        Transparency = 0.05,
        StrokeColor = Color3.fromRGB(255, 0, 255),
        StrokeThickness = 2,
    },
    Pastel = {
        PrimaryColor = Color3.fromRGB(230, 210, 230),
        SecondaryColor = Color3.fromRGB(210, 230, 220),
        AccentColor = Color3.fromRGB(180, 140, 200),
        BackgroundColor = Color3.fromRGB(245, 240, 245),
        TextColor = Color3.fromRGB(80, 60, 80),
        Font = Enum.Font.Gotham,
        CornerRadius = UDim.new(0, 14),
        Transparency = 0,
        StrokeColor = Color3.fromRGB(200, 180, 210),
        StrokeThickness = 1,
    },
    Retro = {
        PrimaryColor = Color3.fromRGB(50, 50, 80),
        SecondaryColor = Color3.fromRGB(40, 40, 65),
        AccentColor = Color3.fromRGB(255, 100, 50),
        BackgroundColor = Color3.fromRGB(30, 30, 50),
        TextColor = Color3.fromRGB(255, 200, 100),
        Font = Enum.Font.Arcade,
        CornerRadius = UDim.new(0, 0),
        Transparency = 0,
        StrokeColor = Color3.fromRGB(255, 100, 50),
        StrokeThickness = 2,
    },
}

function ThemeEngine.new()
    local self = setmetatable({}, ThemeEngine)
    self.currentPreset = "Dark"
    self.customOverrides = {}
    self._onChanged = {}
    return self
end

function ThemeEngine:onChange(callback)
    table.insert(self._onChanged, callback)
end

function ThemeEngine:_notify()
    for _, cb in ipairs(self._onChanged) do
        pcall(cb)
    end
end

function ThemeEngine:getPresetNames()
    local names = {}
    for name in pairs(PRESETS) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

function ThemeEngine:setPreset(presetName)
    if not PRESETS[presetName] then
        return false
    end
    self.currentPreset = presetName
    self.customOverrides = {}
    self:_notify()
    return true
end

function ThemeEngine:getActiveTheme()
    local base = PRESETS[self.currentPreset]
    local merged = {}
    for k, v in pairs(base) do
        merged[k] = v
    end
    for k, v in pairs(self.customOverrides) do
        merged[k] = v
    end
    return merged
end

function ThemeEngine:setOverride(property, value)
    self.customOverrides[property] = value
    self:_notify()
end

function ThemeEngine:clearOverride(property)
    self.customOverrides[property] = nil
    self:_notify()
end

function ThemeEngine:getPresetValue(property)
    local base = PRESETS[self.currentPreset]
    return base and base[property]
end

function ThemeEngine:isOverridden(property)
    return self.customOverrides[property] ~= nil
end

function ThemeEngine:resolveNodeProperties(node)
    local theme = self:getActiveTheme()
    local resolved = {}

    for k, v in pairs(node.Properties) do
        resolved[k] = v
    end

    local nodeType = node.Type
    if nodeType == "Frame" or nodeType == "ScrollingFrame" or nodeType == "CanvasGroup" then
        resolved.BackgroundColor3 = resolved.BackgroundColor3 or theme.PrimaryColor
        resolved.BackgroundTransparency = resolved.BackgroundTransparency or theme.Transparency
    elseif nodeType == "TextButton" then
        resolved.BackgroundColor3 = resolved.BackgroundColor3 or theme.AccentColor
        resolved.TextColor3 = resolved.TextColor3 or theme.TextColor
        resolved.Font = resolved.Font or theme.Font
    elseif nodeType == "TextLabel" then
        resolved.BackgroundTransparency = resolved.BackgroundTransparency or 1
        resolved.TextColor3 = resolved.TextColor3 or theme.TextColor
        resolved.Font = resolved.Font or theme.Font
    elseif nodeType == "TextBox" then
        resolved.BackgroundColor3 = resolved.BackgroundColor3 or theme.SecondaryColor
        resolved.TextColor3 = resolved.TextColor3 or theme.TextColor
        resolved.Font = resolved.Font or theme.Font
    elseif nodeType == "ImageLabel" or nodeType == "ImageButton" then
        resolved.BackgroundTransparency = resolved.BackgroundTransparency or 1
    end

    for k, v in pairs(node.ThemeOverrides) do
        resolved[k] = v
    end

    return resolved
end

function ThemeEngine:bulkApplyOverride(rootNode, targetType, property, value)
    if rootNode.Type == targetType then
        rootNode.ThemeOverrides[property] = value
    end
    for _, child in ipairs(rootNode.Children) do
        self:bulkApplyOverride(child, targetType, property, value)
    end
end

return ThemeEngine
