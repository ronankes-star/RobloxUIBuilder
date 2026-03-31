-- Plugin.lua
-- Roblox UI Builder Plugin entry point

local toolbar = plugin:CreateToolbar("UI Builder")
local toggleButton = toolbar:CreateButton(
    "UI Builder",
    "Open the UI Builder plugin",
    "rbxassetid://6031071050"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
    Enum.InitialDockState.Right,
    false,
    false,
    400,
    600,
    300,
    400
)

local widget = plugin:CreateDockWidgetPluginGui("UIBuilderWidget", widgetInfo)
widget.Title = "UI Builder"

local WidgetUI = require(script.Parent.Modules.WidgetUI)
local ui = WidgetUI.new(widget)

toggleButton.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)
