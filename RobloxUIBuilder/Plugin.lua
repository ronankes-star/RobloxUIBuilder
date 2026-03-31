-- Plugin.lua
-- Roblox UI Builder Plugin entry point

local toolbar = plugin:CreateToolbar("UI Builder")
local toggleButton = toolbar:CreateButton(
    "UI Builder",
    "Open the UI Builder plugin",
    "rbxassetid://6031071050" -- grid icon
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
    Enum.InitialDockState.Right,
    false,  -- initially disabled
    false,  -- override previous enabled state
    400,    -- default width
    600,    -- default height
    300,    -- minimum width
    400     -- minimum height
)

local widget = plugin:CreateDockWidgetPluginGui("UIBuilderWidget", widgetInfo)
widget.Title = "UI Builder"

-- Tab state
local currentTab = "Templates"
local tabFrames = {}
local tabButtons = {}

-- Root container
local root = Instance.new("Frame")
root.Name = "Root"
root.Size = UDim2.new(1, 0, 1, 0)
root.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
root.BorderSizePixel = 0
root.Parent = widget

-- Tab bar at top
local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.Size = UDim2.new(1, 0, 0, 36)
tabBar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
tabBar.BorderSizePixel = 0
tabBar.Parent = root

local tabBarLayout = Instance.new("UIListLayout")
tabBarLayout.FillDirection = Enum.FillDirection.Horizontal
tabBarLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabBarLayout.Parent = tabBar

-- Content area below tab bar
local contentArea = Instance.new("Frame")
contentArea.Name = "ContentArea"
contentArea.Size = UDim2.new(1, 0, 1, -36)
contentArea.Position = UDim2.new(0, 0, 0, 36)
contentArea.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
contentArea.BorderSizePixel = 0
contentArea.Parent = root

-- Create tab frames and buttons
local tabNames = {"Templates", "Builder", "Theme", "Preview"}

local function switchTab(tabName)
    currentTab = tabName
    for name, frame in pairs(tabFrames) do
        frame.Visible = (name == tabName)
    end
    for name, btn in pairs(tabButtons) do
        if name == tabName then
            btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
            btn.TextColor3 = Color3.fromRGB(150, 150, 150)
        end
    end
end

for i, tabName in ipairs(tabNames) do
    -- Tab button
    local btn = Instance.new("TextButton")
    btn.Name = tabName .. "Tab"
    btn.Size = UDim2.new(0.25, 0, 1, 0)
    btn.LayoutOrder = i
    btn.Text = tabName
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.BorderSizePixel = 0
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    btn.TextColor3 = Color3.fromRGB(150, 150, 150)
    btn.Parent = tabBar
    tabButtons[tabName] = btn

    btn.MouseButton1Click:Connect(function()
        switchTab(tabName)
    end)

    -- Tab content frame
    local frame = Instance.new("Frame")
    frame.Name = tabName .. "Content"
    frame.Size = UDim2.new(1, 0, 1, 0)
    frame.BackgroundTransparency = 1
    frame.Visible = false
    frame.Parent = contentArea
    tabFrames[tabName] = frame
end

-- Default to Templates tab
switchTab("Templates")

-- Toggle widget visibility
local function onToggle()
    widget.Enabled = not widget.Enabled
end

toggleButton.Click:Connect(onToggle)
