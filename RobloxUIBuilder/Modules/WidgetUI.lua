-- WidgetUI.lua
-- All plugin widget UI: tabs, panels, controls

local ComponentBuilder = require(script.Parent.ComponentBuilder)
local TemplateManager = require(script.Parent.TemplateManager)
local ThemeEngine = require(script.Parent.ThemeEngine)
local TreeModel = require(script.Parent.TreeModel)
local PreviewRenderer = require(script.Parent.PreviewRenderer)
local UIFactory = require(script.Parent.UIFactory)
local ScriptTemplates = require(script.Parent.ScriptTemplates)

local WidgetUI = {}
WidgetUI.__index = WidgetUI

function WidgetUI.new(widget)
    local self = setmetatable({}, WidgetUI)
    self.widget = widget
    self.treeModel = TreeModel.new()
    self.themeEngine = ThemeEngine.new()
    self.previewRenderer = PreviewRenderer.new(self.themeEngine)
    self.uiFactory = UIFactory.new(self.themeEngine)
    self.tabFrames = {}
    self.tabButtons = {}
    self.currentTab = "Templates"

    self._treeListFrame = nil
    self._propertyFrame = nil
    self._selectedNodeLabel = nil

    self:_buildShell()
    self:_buildTemplatesTab()
    self:_buildBuilderTab()
    self:_buildThemeTab()
    self:_buildPreviewTab()
    self:_switchTab("Templates")

    self.treeModel:onChange(function()
        self:_refreshTreeView()
        self:_refreshPropertyEditor()
        self:_refreshPreview()
    end)
    self.themeEngine:onChange(function()
        self:_refreshPreview()
    end)

    return self
end

function WidgetUI:_buildShell()
    local root = Instance.new("Frame")
    root.Name = "Root"
    root.Size = UDim2.new(1, 0, 1, 0)
    root.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    root.BorderSizePixel = 0
    root.Parent = self.widget
    self._root = root

    local tabBar = Instance.new("Frame")
    tabBar.Name = "TabBar"
    tabBar.Size = UDim2.new(1, 0, 0, 36)
    tabBar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    tabBar.BorderSizePixel = 0
    tabBar.Parent = root

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = tabBar

    local contentArea = Instance.new("Frame")
    contentArea.Name = "ContentArea"
    contentArea.Size = UDim2.new(1, 0, 1, -36)
    contentArea.Position = UDim2.new(0, 0, 0, 36)
    contentArea.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    contentArea.BorderSizePixel = 0
    contentArea.Parent = root
    self._contentArea = contentArea

    local tabNames = {"Templates", "Builder", "Theme", "Preview"}
    for i, name in ipairs(tabNames) do
        local btn = Instance.new("TextButton")
        btn.Name = name .. "Tab"
        btn.Size = UDim2.new(0.25, 0, 1, 0)
        btn.LayoutOrder = i
        btn.Text = name
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 13
        btn.BorderSizePixel = 0
        btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        btn.TextColor3 = Color3.fromRGB(150, 150, 150)
        btn.Parent = tabBar
        self.tabButtons[name] = btn

        btn.MouseButton1Click:Connect(function()
            self:_switchTab(name)
        end)

        local frame = Instance.new("Frame")
        frame.Name = name .. "Content"
        frame.Size = UDim2.new(1, 0, 1, 0)
        frame.BackgroundTransparency = 1
        frame.Visible = false
        frame.Parent = contentArea
        self.tabFrames[name] = frame
    end
end

function WidgetUI:_switchTab(tabName)
    self.currentTab = tabName
    for name, frame in pairs(self.tabFrames) do
        frame.Visible = (name == tabName)
    end
    for name, btn in pairs(self.tabButtons) do
        if name == tabName then
            btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
            btn.TextColor3 = Color3.fromRGB(150, 150, 150)
        end
    end
    if tabName == "Preview" then
        self:_refreshPreview()
    end
end

function WidgetUI:_buildTemplatesTab()
    local container = self.tabFrames["Templates"]

    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "TemplateScroll"
    scroll.Size = UDim2.new(1, -10, 1, -10)
    scroll.Position = UDim2.new(0, 5, 0, 5)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.BorderSizePixel = 0
    scroll.Parent = container

    local listLayout = Instance.new("UIListLayout")
    listLayout.FillDirection = Enum.FillDirection.Vertical
    listLayout.Padding = UDim.new(0, 6)
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Parent = scroll

    local templates = TemplateManager.validateAll()
    local currentCategory = ""
    local order = 0

    for _, template in ipairs(templates) do
        if template.Category ~= currentCategory then
            currentCategory = template.Category
            order = order + 1
            local header = Instance.new("TextLabel")
            header.Name = "Category_" .. currentCategory
            header.Size = UDim2.new(1, 0, 0, 28)
            header.Text = "  " .. currentCategory
            header.Font = Enum.Font.GothamBold
            header.TextSize = 14
            header.TextColor3 = Color3.fromRGB(180, 180, 180)
            header.TextXAlignment = Enum.TextXAlignment.Left
            header.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
            header.BorderSizePixel = 0
            header.LayoutOrder = order
            header.Parent = scroll
        end

        order = order + 1
        local card = Instance.new("TextButton")
        card.Name = "Template_" .. template.Name
        card.Size = UDim2.new(1, 0, 0, 52)
        card.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
        card.BorderSizePixel = 0
        card.Text = ""
        card.LayoutOrder = order
        card.AutoButtonColor = true
        card.Parent = scroll

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 6)
        corner.Parent = card

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Name = "Name"
        nameLabel.Size = UDim2.new(1, -16, 0, 22)
        nameLabel.Position = UDim2.new(0, 10, 0, 6)
        nameLabel.Text = template.Name
        nameLabel.Font = Enum.Font.GothamBold
        nameLabel.TextSize = 14
        nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.BackgroundTransparency = 1
        nameLabel.Parent = card

        local descLabel = Instance.new("TextLabel")
        descLabel.Name = "Desc"
        descLabel.Size = UDim2.new(1, -16, 0, 18)
        descLabel.Position = UDim2.new(0, 10, 0, 28)
        descLabel.Text = template.Description
        descLabel.Font = Enum.Font.Gotham
        descLabel.TextSize = 11
        descLabel.TextColor3 = Color3.fromRGB(140, 140, 140)
        descLabel.TextXAlignment = Enum.TextXAlignment.Left
        descLabel.BackgroundTransparency = 1
        descLabel.Parent = card

        card.MouseButton1Click:Connect(function()
            self.treeModel:loadTree(template.Tree)
            self:_switchTab("Builder")
        end)
    end
end

function WidgetUI:_buildBuilderTab()
    local container = self.tabFrames["Builder"]

    -- Left: Component Palette (25%)
    local palette = Instance.new("ScrollingFrame")
    palette.Name = "Palette"
    palette.Size = UDim2.new(0.25, -2, 1, -32)
    palette.Position = UDim2.new(0, 0, 0, 0)
    palette.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    palette.BorderSizePixel = 0
    palette.ScrollBarThickness = 3
    palette.CanvasSize = UDim2.new(0, 0, 0, 0)
    palette.AutomaticCanvasSize = Enum.AutomaticSize.Y
    palette.Parent = container

    local paletteLayout = Instance.new("UIListLayout")
    paletteLayout.Padding = UDim.new(0, 2)
    paletteLayout.SortOrder = Enum.SortOrder.LayoutOrder
    paletteLayout.Parent = palette

    local order = 0
    for _, category in ipairs(ComponentBuilder.CATEGORIES) do
        order = order + 1
        local catLabel = Instance.new("TextLabel")
        catLabel.Size = UDim2.new(1, 0, 0, 22)
        catLabel.Text = " " .. category.Name
        catLabel.Font = Enum.Font.GothamBold
        catLabel.TextSize = 11
        catLabel.TextColor3 = Color3.fromRGB(140, 140, 140)
        catLabel.TextXAlignment = Enum.TextXAlignment.Left
        catLabel.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
        catLabel.BorderSizePixel = 0
        catLabel.LayoutOrder = order
        catLabel.Parent = palette

        for _, compName in ipairs(category.Components) do
            order = order + 1
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 24)
            btn.Text = "  + " .. compName
            btn.Font = Enum.Font.Gotham
            btn.TextSize = 12
            btn.TextColor3 = Color3.fromRGB(200, 200, 200)
            btn.TextXAlignment = Enum.TextXAlignment.Left
            btn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
            btn.BorderSizePixel = 0
            btn.LayoutOrder = order
            btn.AutoButtonColor = true
            btn.Parent = palette

            btn.MouseEnter:Connect(function()
                btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
            end)
            btn.MouseLeave:Connect(function()
                btn.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
            end)

            btn.MouseButton1Click:Connect(function()
                local defaults = ComponentBuilder.getDefaults(compName)
                self.treeModel:addChild(self.treeModel.selectedNode, compName, compName, defaults)
            end)
        end
    end

    -- Center: Tree View (40%)
    local treePanel = Instance.new("Frame")
    treePanel.Name = "TreePanel"
    treePanel.Size = UDim2.new(0.4, -4, 1, -32)
    treePanel.Position = UDim2.new(0.25, 2, 0, 0)
    treePanel.BackgroundColor3 = Color3.fromRGB(32, 32, 32)
    treePanel.BorderSizePixel = 0
    treePanel.Parent = container

    local actionBar = Instance.new("Frame")
    actionBar.Name = "ActionBar"
    actionBar.Size = UDim2.new(1, 0, 0, 26)
    actionBar.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
    actionBar.BorderSizePixel = 0
    actionBar.Parent = treePanel

    local actionLayout = Instance.new("UIListLayout")
    actionLayout.FillDirection = Enum.FillDirection.Horizontal
    actionLayout.Padding = UDim.new(0, 2)
    actionLayout.SortOrder = Enum.SortOrder.LayoutOrder
    actionLayout.Parent = actionBar

    local actions = {
        {Text = "Up", Order = 1, Callback = function()
            local parent = self.treeModel:findParent(self.treeModel.selectedNode)
            if parent then self.treeModel:moveNode(parent, self.treeModel.selectedNode, -1) end
        end},
        {Text = "Dn", Order = 2, Callback = function()
            local parent = self.treeModel:findParent(self.treeModel.selectedNode)
            if parent then self.treeModel:moveNode(parent, self.treeModel.selectedNode, 1) end
        end},
        {Text = "Del", Order = 3, Callback = function()
            local node = self.treeModel.selectedNode
            if node == self.treeModel.root then return end
            local parent = self.treeModel:findParent(node)
            if parent then self.treeModel:removeNode(parent, node) end
        end},
        {Text = "Dup", Order = 4, Callback = function()
            local node = self.treeModel.selectedNode
            if node == self.treeModel.root then return end
            local parent = self.treeModel:findParent(node)
            if parent then self.treeModel:duplicateNode(parent, node) end
        end},
        {Text = "Undo", Order = 5, Callback = function()
            self.treeModel:undo()
        end},
    }

    for _, action in ipairs(actions) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 40, 1, -4)
        btn.Text = action.Text
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextColor3 = Color3.fromRGB(200, 200, 200)
        btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        btn.BorderSizePixel = 0
        btn.LayoutOrder = action.Order
        btn.Parent = actionBar
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 4)
        c.Parent = btn
        btn.MouseButton1Click:Connect(action.Callback)
    end

    local treeScroll = Instance.new("ScrollingFrame")
    treeScroll.Name = "TreeList"
    treeScroll.Size = UDim2.new(1, 0, 1, -28)
    treeScroll.Position = UDim2.new(0, 0, 0, 28)
    treeScroll.BackgroundTransparency = 1
    treeScroll.ScrollBarThickness = 3
    treeScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    treeScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    treeScroll.BorderSizePixel = 0
    treeScroll.Parent = treePanel
    self._treeListFrame = treeScroll

    local treeLayout = Instance.new("UIListLayout")
    treeLayout.Padding = UDim.new(0, 1)
    treeLayout.SortOrder = Enum.SortOrder.LayoutOrder
    treeLayout.Parent = treeScroll

    -- Right: Property Editor (35%)
    local propPanel = Instance.new("ScrollingFrame")
    propPanel.Name = "PropertyPanel"
    propPanel.Size = UDim2.new(0.35, -2, 1, -32)
    propPanel.Position = UDim2.new(0.65, 2, 0, 0)
    propPanel.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    propPanel.BorderSizePixel = 0
    propPanel.ScrollBarThickness = 3
    propPanel.CanvasSize = UDim2.new(0, 0, 0, 0)
    propPanel.AutomaticCanvasSize = Enum.AutomaticSize.Y
    propPanel.Parent = container
    self._propertyFrame = propPanel

    local propLayout = Instance.new("UIListLayout")
    propLayout.Padding = UDim.new(0, 2)
    propLayout.SortOrder = Enum.SortOrder.LayoutOrder
    propLayout.Parent = propPanel

    -- Bottom bar
    local bottomBar = Instance.new("Frame")
    bottomBar.Name = "BottomBar"
    bottomBar.Size = UDim2.new(1, 0, 0, 30)
    bottomBar.Position = UDim2.new(0, 0, 1, -30)
    bottomBar.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
    bottomBar.BorderSizePixel = 0
    bottomBar.Parent = container

    local clearBtn = Instance.new("TextButton")
    clearBtn.Size = UDim2.new(0, 80, 0, 24)
    clearBtn.Position = UDim2.new(0, 5, 0, 3)
    clearBtn.Text = "Clear All"
    clearBtn.Font = Enum.Font.GothamBold
    clearBtn.TextSize = 12
    clearBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
    clearBtn.BackgroundColor3 = Color3.fromRGB(60, 30, 30)
    clearBtn.BorderSizePixel = 0
    clearBtn.Parent = bottomBar
    local cc = Instance.new("UICorner")
    cc.CornerRadius = UDim.new(0, 4)
    cc.Parent = clearBtn
    clearBtn.MouseButton1Click:Connect(function()
        self.treeModel:clear()
    end)

    -- Export button
    local exportBtn = Instance.new("TextButton")
    exportBtn.Size = UDim2.new(0, 80, 0, 24)
    exportBtn.Position = UDim2.new(0, 90, 0, 3)
    exportBtn.Text = "Export"
    exportBtn.Font = Enum.Font.GothamBold
    exportBtn.TextSize = 12
    exportBtn.TextColor3 = Color3.fromRGB(200, 200, 255)
    exportBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 70)
    exportBtn.BorderSizePixel = 0
    exportBtn.Parent = bottomBar

    local ec = Instance.new("UICorner")
    ec.CornerRadius = UDim.new(0, 4)
    ec.Parent = exportBtn

    exportBtn.MouseButton1Click:Connect(function()
        local HttpService = game:GetService("HttpService")
        local serialized = self.treeModel:serialize(self.treeModel.root)
        local json = HttpService:JSONEncode(serialized)
        local export = Instance.new("StringValue")
        export.Name = "UIBuilder_Export_" .. os.date("%H%M%S")
        export.Value = json
        export.Parent = game:GetService("ServerStorage")
        game:GetService("Selection"):Set({export})
        exportBtn.Text = "Exported!"
        task.delay(1.5, function()
            exportBtn.Text = "Export"
        end)
    end)

    -- Import button
    local importBtn = Instance.new("TextButton")
    importBtn.Size = UDim2.new(0, 80, 0, 24)
    importBtn.Position = UDim2.new(0, 175, 0, 3)
    importBtn.Text = "Import"
    importBtn.Font = Enum.Font.GothamBold
    importBtn.TextSize = 12
    importBtn.TextColor3 = Color3.fromRGB(200, 255, 200)
    importBtn.BackgroundColor3 = Color3.fromRGB(40, 70, 40)
    importBtn.BorderSizePixel = 0
    importBtn.Parent = bottomBar

    local imc = Instance.new("UICorner")
    imc.CornerRadius = UDim.new(0, 4)
    imc.Parent = importBtn

    importBtn.MouseButton1Click:Connect(function()
        local HttpService = game:GetService("HttpService")
        local selection = game:GetService("Selection"):Get()
        if #selection == 1 and selection[1]:IsA("StringValue") then
            local success, data = pcall(function()
                return HttpService:JSONDecode(selection[1].Value)
            end)
            if success and data and data.Type and data.Children then
                self.treeModel:loadTree(data)
                importBtn.Text = "Imported!"
            else
                importBtn.Text = "Invalid!"
            end
        else
            importBtn.Text = "Select a StringValue"
        end
        task.delay(1.5, function()
            importBtn.Text = "Import"
        end)
    end)

    self:_refreshTreeView()
end

function WidgetUI:_refreshTreeView()
    if not self._treeListFrame then return end
    for _, child in ipairs(self._treeListFrame:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end

    local order = 0
    local function renderNode(node, depth)
        order = order + 1
        local indent = string.rep("    ", depth)
        local isSelected = (node == self.treeModel.selectedNode)

        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, 0, 0, 22)
        row.Text = indent .. node.Name .. " [" .. node.Type .. "]"
        row.Font = Enum.Font.Gotham
        row.TextSize = 12
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.TextColor3 = isSelected and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(200, 200, 200)
        row.BackgroundColor3 = isSelected and Color3.fromRGB(45, 45, 60) or Color3.fromRGB(32, 32, 32)
        row.BorderSizePixel = 0
        row.LayoutOrder = order
        row.Parent = self._treeListFrame

        row.MouseButton1Click:Connect(function()
            self.treeModel.selectedNode = node
            self:_refreshTreeView()
            self:_refreshPropertyEditor()
        end)

        for _, child in ipairs(node.Children) do
            renderNode(child, depth + 1)
        end
    end

    renderNode(self.treeModel.root, 0)
end

function WidgetUI:_refreshPropertyEditor()
    if not self._propertyFrame then return end
    for _, child in ipairs(self._propertyFrame:GetChildren()) do
        if not child:IsA("UIListLayout") then child:Destroy() end
    end

    local node = self.treeModel.selectedNode
    if not node then return end

    local order = 0

    order = order + 1
    local header = Instance.new("TextLabel")
    header.Size = UDim2.new(1, 0, 0, 28)
    header.Text = "  " .. node.Name .. " (" .. node.Type .. ")"
    header.Font = Enum.Font.GothamBold
    header.TextSize = 13
    header.TextColor3 = Color3.fromRGB(0, 170, 255)
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
    header.BorderSizePixel = 0
    header.LayoutOrder = order
    header.Parent = self._propertyFrame

    order = order + 1
    local nameRow = self:_createPropertyRow("Name", node.Name, order, function(val)
        node.Name = val
        self:_refreshTreeView()
    end)
    nameRow.Parent = self._propertyFrame

    for propName, value in pairs(node.Properties) do
        order = order + 1
        local row = self:_createPropertyRow(propName, tostring(value), order, function(val)
            local parsed = self:_parseValue(propName, val, value)
            if parsed ~= nil then
                self.treeModel:setProperty(node, propName, parsed)
            end
        end)
        row.Parent = self._propertyFrame
    end
end

function WidgetUI:_createPropertyRow(label, value, layoutOrder, onChanged)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 24)
    row.BackgroundTransparency = 1
    row.LayoutOrder = layoutOrder

    local labelText = Instance.new("TextLabel")
    labelText.Size = UDim2.new(0.45, 0, 1, 0)
    labelText.Text = "  " .. label
    labelText.Font = Enum.Font.Gotham
    labelText.TextSize = 11
    labelText.TextColor3 = Color3.fromRGB(160, 160, 160)
    labelText.TextXAlignment = Enum.TextXAlignment.Left
    labelText.BackgroundTransparency = 1
    labelText.Parent = row

    local help = ComponentBuilder.getPropertyHelp(label)
    if help ~= "No description available" then
        local helpBtn = Instance.new("TextButton")
        helpBtn.Size = UDim2.new(0, 14, 0, 14)
        helpBtn.Position = UDim2.new(0.45, -18, 0, 5)
        helpBtn.Text = "?"
        helpBtn.Font = Enum.Font.GothamBold
        helpBtn.TextSize = 9
        helpBtn.TextColor3 = Color3.fromRGB(120, 120, 120)
        helpBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        helpBtn.BorderSizePixel = 0
        helpBtn.Parent = row
        local hc = Instance.new("UICorner")
        hc.CornerRadius = UDim.new(1, 0)
        hc.Parent = helpBtn
    end

    local input = Instance.new("TextBox")
    input.Size = UDim2.new(0.55, -4, 1, -4)
    input.Position = UDim2.new(0.45, 2, 0, 2)
    input.Text = value
    input.Font = Enum.Font.Code
    input.TextSize = 11
    input.TextColor3 = Color3.fromRGB(220, 220, 220)
    input.BackgroundColor3 = Color3.fromRGB(42, 42, 42)
    input.BorderSizePixel = 0
    input.ClearTextOnFocus = false
    input.Parent = row
    local ic = Instance.new("UICorner")
    ic.CornerRadius = UDim.new(0, 4)
    ic.Parent = input

    input.FocusLost:Connect(function(enterPressed)
        if onChanged then onChanged(input.Text) end
    end)

    return row
end

function WidgetUI:_parseValue(propName, text, originalValue)
    local t = typeof(originalValue)
    if t == "string" then
        return text
    elseif t == "number" then
        return tonumber(text)
    elseif t == "boolean" then
        return text:lower() == "true"
    elseif t == "Color3" then
        local r, g, b = text:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
        if r and g and b then
            return Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b))
        end
    elseif t == "UDim2" then
        local sx, ox, sy, oy = text:match("([%d%.%-]+)%s*,%s*([%d%.%-]+)%s*,%s*([%d%.%-]+)%s*,%s*([%d%.%-]+)")
        if sx then
            return UDim2.new(tonumber(sx), tonumber(ox), tonumber(sy), tonumber(oy))
        end
    elseif t == "Vector2" then
        local x, y = text:match("([%d%.%-]+)%s*,%s*([%d%.%-]+)")
        if x then
            return Vector2.new(tonumber(x), tonumber(y))
        end
    end
    return nil
end

function WidgetUI:_buildThemeTab()
    local container = self.tabFrames["Theme"]

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -10, 1, -10)
    scroll.Position = UDim2.new(0, 5, 0, 5)
    scroll.BackgroundTransparency = 1
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.BorderSizePixel = 0
    scroll.Parent = container

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll

    local presetHeader = Instance.new("TextLabel")
    presetHeader.Size = UDim2.new(1, 0, 0, 26)
    presetHeader.Text = "  Preset Themes"
    presetHeader.Font = Enum.Font.GothamBold
    presetHeader.TextSize = 14
    presetHeader.TextColor3 = Color3.fromRGB(180, 180, 180)
    presetHeader.TextXAlignment = Enum.TextXAlignment.Left
    presetHeader.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
    presetHeader.BorderSizePixel = 0
    presetHeader.LayoutOrder = 1
    presetHeader.Parent = scroll

    local presetNames = self.themeEngine:getPresetNames()
    for i, presetName in ipairs(presetNames) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 32)
        btn.Text = "  " .. presetName
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 13
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.TextColor3 = Color3.fromRGB(220, 220, 220)
        btn.BackgroundColor3 = (presetName == self.themeEngine.currentPreset)
            and Color3.fromRGB(0, 100, 180) or Color3.fromRGB(45, 45, 45)
        btn.BorderSizePixel = 0
        btn.LayoutOrder = 1 + i
        btn.Parent = scroll
        local bc = Instance.new("UICorner")
        bc.CornerRadius = UDim.new(0, 6)
        bc.Parent = btn

        btn.MouseButton1Click:Connect(function()
            self.themeEngine:setPreset(presetName)
            for _, child in ipairs(scroll:GetChildren()) do
                if child:IsA("TextButton") and child.LayoutOrder > 1 and child.LayoutOrder <= 1 + #presetNames then
                    child.BackgroundColor3 = (child.Text:find(presetName))
                        and Color3.fromRGB(0, 100, 180) or Color3.fromRGB(45, 45, 45)
                end
            end
        end)
    end

    local overrideOrder = 2 + #presetNames
    local overrideHeader = Instance.new("TextLabel")
    overrideHeader.Size = UDim2.new(1, 0, 0, 26)
    overrideHeader.Text = "  Custom Overrides"
    overrideHeader.Font = Enum.Font.GothamBold
    overrideHeader.TextSize = 14
    overrideHeader.TextColor3 = Color3.fromRGB(180, 180, 180)
    overrideHeader.TextXAlignment = Enum.TextXAlignment.Left
    overrideHeader.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
    overrideHeader.BorderSizePixel = 0
    overrideHeader.LayoutOrder = overrideOrder
    overrideHeader.Parent = scroll

    local colorProps = {"PrimaryColor", "SecondaryColor", "AccentColor", "BackgroundColor", "TextColor", "StrokeColor"}
    for i, prop in ipairs(colorProps) do
        overrideOrder = overrideOrder + 1
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 28)
        row.BackgroundTransparency = 1
        row.LayoutOrder = overrideOrder
        row.Parent = scroll

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(0.45, 0, 1, 0)
        lbl.Text = "  " .. prop
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 11
        lbl.TextColor3 = Color3.fromRGB(160, 160, 160)
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.BackgroundTransparency = 1
        lbl.Parent = row

        local inp = Instance.new("TextBox")
        inp.Size = UDim2.new(0.4, 0, 0, 22)
        inp.Position = UDim2.new(0.45, 0, 0, 3)
        inp.PlaceholderText = "R, G, B"
        inp.Font = Enum.Font.Code
        inp.TextSize = 11
        inp.TextColor3 = Color3.fromRGB(220, 220, 220)
        inp.BackgroundColor3 = Color3.fromRGB(42, 42, 42)
        inp.BorderSizePixel = 0
        inp.ClearTextOnFocus = false
        inp.Parent = row
        local inputCorner = Instance.new("UICorner")
        inputCorner.CornerRadius = UDim.new(0, 4)
        inputCorner.Parent = inp

        local resetBtn = Instance.new("TextButton")
        resetBtn.Size = UDim2.new(0, 30, 0, 22)
        resetBtn.Position = UDim2.new(0.85, 4, 0, 3)
        resetBtn.Text = "X"
        resetBtn.Font = Enum.Font.GothamBold
        resetBtn.TextSize = 10
        resetBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
        resetBtn.BackgroundColor3 = Color3.fromRGB(50, 30, 30)
        resetBtn.BorderSizePixel = 0
        resetBtn.Parent = row
        local rc = Instance.new("UICorner")
        rc.CornerRadius = UDim.new(0, 4)
        rc.Parent = resetBtn

        inp.FocusLost:Connect(function()
            local r, g, b = inp.Text:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
            if r and g and b then
                self.themeEngine:setOverride(prop, Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b)))
                inp.TextColor3 = Color3.fromRGB(220, 220, 220)
            else
                inp.TextColor3 = Color3.fromRGB(255, 80, 80)
            end
        end)

        resetBtn.MouseButton1Click:Connect(function()
            self.themeEngine:clearOverride(prop)
            inp.Text = ""
            inp.TextColor3 = Color3.fromRGB(220, 220, 220)
        end)
    end
end

function WidgetUI:_buildPreviewTab()
    local container = self.tabFrames["Preview"]

    local previewFrame = Instance.new("Frame")
    previewFrame.Name = "PreviewArea"
    previewFrame.Size = UDim2.new(1, -10, 1, -90)
    previewFrame.Position = UDim2.new(0, 5, 0, 5)
    previewFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    previewFrame.BorderSizePixel = 0
    previewFrame.ClipsDescendants = true
    previewFrame.Parent = container
    local pc = Instance.new("UICorner")
    pc.CornerRadius = UDim.new(0, 8)
    pc.Parent = previewFrame
    self.previewRenderer:setPreviewContainer(previewFrame)

    local controlBar = Instance.new("Frame")
    controlBar.Name = "Controls"
    controlBar.Size = UDim2.new(1, -10, 0, 78)
    controlBar.Position = UDim2.new(0, 5, 1, -83)
    controlBar.BackgroundTransparency = 1
    controlBar.Parent = container

    local destLabel = Instance.new("TextLabel")
    destLabel.Size = UDim2.new(0, 80, 0, 24)
    destLabel.Text = "Place in:"
    destLabel.Font = Enum.Font.GothamBold
    destLabel.TextSize = 12
    destLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
    destLabel.TextXAlignment = Enum.TextXAlignment.Left
    destLabel.BackgroundTransparency = 1
    destLabel.Parent = controlBar

    local destinations = {"StarterGui", "BillboardGui", "SurfaceGui"}
    self._selectedDestination = "StarterGui"

    local destBtnFrame = Instance.new("Frame")
    destBtnFrame.Size = UDim2.new(1, 0, 0, 26)
    destBtnFrame.Position = UDim2.new(0, 0, 0, 24)
    destBtnFrame.BackgroundTransparency = 1
    destBtnFrame.Parent = controlBar
    local destLayout = Instance.new("UIListLayout")
    destLayout.FillDirection = Enum.FillDirection.Horizontal
    destLayout.Padding = UDim.new(0, 4)
    destLayout.Parent = destBtnFrame

    for i, dest in ipairs(destinations) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 90, 0, 26)
        btn.Text = dest
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 11
        btn.TextColor3 = Color3.fromRGB(220, 220, 220)
        btn.BackgroundColor3 = (dest == "StarterGui") and Color3.fromRGB(0, 100, 180) or Color3.fromRGB(45, 45, 45)
        btn.BorderSizePixel = 0
        btn.LayoutOrder = i
        btn.Parent = destBtnFrame
        local dc = Instance.new("UICorner")
        dc.CornerRadius = UDim.new(0, 4)
        dc.Parent = btn

        btn.MouseButton1Click:Connect(function()
            self._selectedDestination = dest
            for _, child in ipairs(destBtnFrame:GetChildren()) do
                if child:IsA("TextButton") then
                    child.BackgroundColor3 = (child.Text == dest)
                        and Color3.fromRGB(0, 100, 180) or Color3.fromRGB(45, 45, 45)
                end
            end
        end)
    end

    local placeBtn = Instance.new("TextButton")
    placeBtn.Size = UDim2.new(0.48, 0, 0, 28)
    placeBtn.Position = UDim2.new(0, 0, 0, 54)
    placeBtn.Text = "Place in Game"
    placeBtn.Font = Enum.Font.GothamBold
    placeBtn.TextSize = 14
    placeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    placeBtn.BackgroundColor3 = Color3.fromRGB(0, 140, 60)
    placeBtn.BorderSizePixel = 0
    placeBtn.Parent = controlBar
    local plc = Instance.new("UICorner")
    plc.CornerRadius = UDim.new(0, 6)
    plc.Parent = placeBtn

    placeBtn.MouseButton1Click:Connect(function()
        local dest = self._selectedDestination
        local target = nil
        if dest == "BillboardGui" or dest == "SurfaceGui" then
            local selection = game:GetService("Selection"):Get()
            if #selection > 0 and selection[1]:IsA("BasePart") then
                target = selection[1]
            else
                warn("[UIBuilder] Select a Part in the Explorer first for " .. dest)
                return
            end
        end
        local result = self.uiFactory:placeInGame(self.treeModel.root, dest, target)
        if result then
            print("[UIBuilder] UI placed successfully in " .. dest)
            game:GetService("Selection"):Set({result})
        end
    end)

    local scriptBtn = Instance.new("TextButton")
    scriptBtn.Size = UDim2.new(0.48, 0, 0, 28)
    scriptBtn.Position = UDim2.new(0.52, 0, 0, 54)
    scriptBtn.Text = "Script Templates"
    scriptBtn.Font = Enum.Font.GothamBold
    scriptBtn.TextSize = 14
    scriptBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    scriptBtn.BackgroundColor3 = Color3.fromRGB(100, 60, 180)
    scriptBtn.BorderSizePixel = 0
    scriptBtn.Parent = controlBar
    local sc = Instance.new("UICorner")
    sc.CornerRadius = UDim.new(0, 6)
    sc.Parent = scriptBtn

    self._scriptPanelVisible = false
    scriptBtn.MouseButton1Click:Connect(function()
        self._scriptPanelVisible = not self._scriptPanelVisible
        self:_toggleScriptPanel()
    end)

    local scriptPanel = Instance.new("ScrollingFrame")
    scriptPanel.Name = "ScriptPanel"
    scriptPanel.Size = UDim2.new(1, -10, 0.6, 0)
    scriptPanel.Position = UDim2.new(0, 5, 0.4, -5)
    scriptPanel.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    scriptPanel.BorderSizePixel = 0
    scriptPanel.ScrollBarThickness = 4
    scriptPanel.CanvasSize = UDim2.new(0, 0, 0, 0)
    scriptPanel.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scriptPanel.Visible = false
    scriptPanel.Parent = container
    self._scriptPanel = scriptPanel
    local spCorner = Instance.new("UICorner")
    spCorner.CornerRadius = UDim.new(0, 8)
    spCorner.Parent = scriptPanel
    local spLayout = Instance.new("UIListLayout")
    spLayout.Padding = UDim.new(0, 4)
    spLayout.SortOrder = Enum.SortOrder.LayoutOrder
    spLayout.Parent = scriptPanel

    local allScripts = ScriptTemplates.getAll()
    for i, scriptTemplate in ipairs(allScripts) do
        local card = Instance.new("Frame")
        card.Size = UDim2.new(1, -10, 0, 60)
        card.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
        card.BorderSizePixel = 0
        card.LayoutOrder = i
        card.Parent = scriptPanel
        local cardCorner = Instance.new("UICorner")
        cardCorner.CornerRadius = UDim.new(0, 6)
        cardCorner.Parent = card

        local catLabel = Instance.new("TextLabel")
        catLabel.Size = UDim2.new(1, 0, 0, 14)
        catLabel.Position = UDim2.new(0, 8, 0, 4)
        catLabel.Text = scriptTemplate.Category
        catLabel.Font = Enum.Font.Gotham
        catLabel.TextSize = 9
        catLabel.TextColor3 = Color3.fromRGB(0, 170, 255)
        catLabel.TextXAlignment = Enum.TextXAlignment.Left
        catLabel.BackgroundTransparency = 1
        catLabel.Parent = card

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Size = UDim2.new(1, -70, 0, 18)
        nameLabel.Position = UDim2.new(0, 8, 0, 18)
        nameLabel.Text = scriptTemplate.Name
        nameLabel.Font = Enum.Font.GothamBold
        nameLabel.TextSize = 13
        nameLabel.TextColor3 = Color3.fromRGB(230, 230, 230)
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.BackgroundTransparency = 1
        nameLabel.Parent = card

        local descLbl = Instance.new("TextLabel")
        descLbl.Size = UDim2.new(1, -16, 0, 16)
        descLbl.Position = UDim2.new(0, 8, 0, 38)
        descLbl.Text = scriptTemplate.Description
        descLbl.Font = Enum.Font.Gotham
        descLbl.TextSize = 10
        descLbl.TextColor3 = Color3.fromRGB(130, 130, 130)
        descLbl.TextXAlignment = Enum.TextXAlignment.Left
        descLbl.BackgroundTransparency = 1
        descLbl.Parent = card

        local copyBtn = Instance.new("TextButton")
        copyBtn.Size = UDim2.new(0, 55, 0, 22)
        copyBtn.Position = UDim2.new(1, -63, 0, 19)
        copyBtn.Text = "Copy"
        copyBtn.Font = Enum.Font.GothamBold
        copyBtn.TextSize = 11
        copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        copyBtn.BackgroundColor3 = Color3.fromRGB(80, 50, 150)
        copyBtn.BorderSizePixel = 0
        copyBtn.Parent = card
        local cpCorner = Instance.new("UICorner")
        cpCorner.CornerRadius = UDim.new(0, 4)
        cpCorner.Parent = copyBtn

        copyBtn.MouseButton1Click:Connect(function()
            local newScript = Instance.new("ModuleScript")
            newScript.Name = "UIBuilder_" .. scriptTemplate.Name:gsub("%s+", "")
            newScript.Source = scriptTemplate.Script
            newScript.Parent = game:GetService("ServerStorage")
            game:GetService("Selection"):Set({newScript})
            copyBtn.Text = "Done!"
            task.delay(1.5, function()
                copyBtn.Text = "Copy"
            end)
        end)
    end
end

function WidgetUI:_toggleScriptPanel()
    if self._scriptPanel then
        self._scriptPanel.Visible = self._scriptPanelVisible
    end
end

function WidgetUI:_refreshPreview()
    self.previewRenderer:renderPreview(self.treeModel.root)
end

return WidgetUI
