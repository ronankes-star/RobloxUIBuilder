# Roblox UI Builder Plugin — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a Roblox Studio plugin that lets users create any GUI through templates or individual components, with theming, live preview, and script templates.

**Architecture:** Single DockWidgetPluginGui with four tabs (Templates, Builder, Theme, Preview). An in-memory tree data model drives all UI generation. Modules are split by responsibility: widget UI, tree model, templates, themes, preview rendering, instance creation, and script templates.

**Tech Stack:** Lua (Roblox Luau), Roblox Studio Plugin API (plugin:CreateToolbar, plugin:CreateDockWidgetPluginGui, DockWidgetPluginGuiInfo)

---

## File Structure

```
RobloxUIBuilder/
  Plugin.lua                  -- Entry point: toolbar, widget, tab routing
  Modules/
    TreeModel.lua             -- Internal tree data structure and manipulation
    WidgetUI.lua              -- All plugin widget UI: tabs, panels, controls
    ComponentBuilder.lua      -- Component palette definitions and add-to-tree logic
    ThemeEngine.lua           -- Theme presets, override merging, bulk operations
    TemplateManager.lua       -- Template definitions (hardcoded trees)
    PreviewRenderer.lua       -- Renders tree into GUI instances for preview
    UIFactory.lua             -- Creates final Roblox GUI instances for placement
    ScriptTemplates.lua       -- Copyable script snippet library
```

Each module is a ModuleScript returning a table. No circular dependencies — dependency flows downward: WidgetUI depends on everything else, Plugin.lua depends on WidgetUI, and the lower modules (TreeModel, ThemeEngine, etc.) are independent of each other.

---

### Task 1: Project Scaffold and Plugin Entry Point

**Files:**
- Create: `RobloxUIBuilder/Plugin.lua`

This task sets up the plugin shell: toolbar button, dockable widget, and four empty tab frames that we'll populate in later tasks.

- [ ] **Step 1: Create the plugin entry point**

Create `RobloxUIBuilder/Plugin.lua`:

```lua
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
```

- [ ] **Step 2: Manual test in Roblox Studio**

1. Place the `RobloxUIBuilder` folder inside `ServerStorage` or as a local plugin in your Roblox Studio plugins folder.
2. Open Roblox Studio. Click the "UI Builder" button on the toolbar.
3. Verify: Widget opens on the right with 4 tab buttons (Templates, Builder, Theme, Preview).
4. Click each tab — verify only that tab's content frame is visible.
5. Click the toolbar button again — verify widget toggles closed.

- [ ] **Step 3: Commit**

```bash
git init
git add RobloxUIBuilder/Plugin.lua
git commit -m "feat: scaffold plugin entry point with tabbed widget shell"
```

---

### Task 2: Tree Data Model

**Files:**
- Create: `RobloxUIBuilder/Modules/TreeModel.lua`

The tree model is the core data structure. Every other module reads or writes to it. This task builds the model with add, remove, move, duplicate, undo, and serialization.

- [ ] **Step 1: Create TreeModel module**

Create `RobloxUIBuilder/Modules/TreeModel.lua`:

```lua
-- TreeModel.lua
-- Internal tree data structure for the UI builder

local TreeModel = {}
TreeModel.__index = TreeModel

function TreeModel.new()
    local self = setmetatable({}, TreeModel)
    self.root = {
        Type = "ScreenGui",
        Name = "Root",
        Properties = {},
        ThemeOverrides = {},
        Children = {},
    }
    self.selectedNode = self.root
    self._undoStack = {}
    self._maxUndo = 20
    self._onChanged = {} -- callback list
    return self
end

function TreeModel:onChange(callback)
    table.insert(self._onChanged, callback)
end

function TreeModel:_notify()
    for _, cb in ipairs(self._onChanged) do
        pcall(cb)
    end
end

function TreeModel:_pushUndo()
    local snapshot = self:serialize(self.root)
    table.insert(self._undoStack, snapshot)
    if #self._undoStack > self._maxUndo then
        table.remove(self._undoStack, 1)
    end
end

function TreeModel:undo()
    if #self._undoStack == 0 then
        return false
    end
    local snapshot = table.remove(self._undoStack)
    self.root = self:deserialize(snapshot)
    self.selectedNode = self.root
    self:_notify()
    return true
end

function TreeModel:createNode(nodeType, name, properties)
    return {
        Type = nodeType,
        Name = name or nodeType,
        Properties = properties or {},
        ThemeOverrides = {},
        Children = {},
    }
end

function TreeModel:addChild(parent, nodeType, name, properties)
    self:_pushUndo()
    local node = self:createNode(nodeType, name, properties)
    table.insert(parent.Children, node)
    self.selectedNode = node
    self:_notify()
    return node
end

function TreeModel:removeNode(parent, node)
    self:_pushUndo()
    for i, child in ipairs(parent.Children) do
        if child == node then
            table.remove(parent.Children, i)
            if self.selectedNode == node then
                self.selectedNode = parent
            end
            self:_notify()
            return true
        end
    end
    return false
end

function TreeModel:findParent(targetNode, searchFrom)
    searchFrom = searchFrom or self.root
    for _, child in ipairs(searchFrom.Children) do
        if child == targetNode then
            return searchFrom
        end
        local found = self:findParent(targetNode, child)
        if found then
            return found
        end
    end
    return nil
end

function TreeModel:moveNode(parent, node, direction)
    self:_pushUndo()
    for i, child in ipairs(parent.Children) do
        if child == node then
            local targetIndex = i + direction
            if targetIndex < 1 or targetIndex > #parent.Children then
                table.remove(self._undoStack) -- revert undo push
                return false
            end
            table.remove(parent.Children, i)
            table.insert(parent.Children, targetIndex, node)
            self:_notify()
            return true
        end
    end
    table.remove(self._undoStack)
    return false
end

function TreeModel:duplicateNode(parent, node)
    self:_pushUndo()
    local serialized = self:serialize(node)
    local copy = self:deserialize(serialized)
    copy.Name = copy.Name .. "_copy"
    table.insert(parent.Children, copy)
    self.selectedNode = copy
    self:_notify()
    return copy
end

function TreeModel:setProperty(node, propName, value)
    self:_pushUndo()
    node.Properties[propName] = value
    self:_notify()
end

function TreeModel:setThemeOverride(node, propName, value)
    self:_pushUndo()
    node.ThemeOverrides[propName] = value
    self:_notify()
end

function TreeModel:clearThemeOverride(node, propName)
    self:_pushUndo()
    node.ThemeOverrides[propName] = nil
    self:_notify()
end

function TreeModel:serialize(node)
    local data = {
        Type = node.Type,
        Name = node.Name,
        Properties = {},
        ThemeOverrides = {},
        Children = {},
    }
    for k, v in pairs(node.Properties) do
        if typeof(v) == "UDim2" then
            data.Properties[k] = {_t = "UDim2", sx = v.X.Scale, ox = v.X.Offset, sy = v.Y.Scale, oy = v.Y.Offset}
        elseif typeof(v) == "Color3" then
            data.Properties[k] = {_t = "Color3", r = v.R, g = v.G, b = v.B}
        elseif typeof(v) == "Vector2" then
            data.Properties[k] = {_t = "Vector2", x = v.X, y = v.Y}
        elseif typeof(v) == "EnumItem" then
            data.Properties[k] = {_t = "Enum", enum = tostring(v.EnumType), value = v.Name}
        else
            data.Properties[k] = v
        end
    end
    for k, v in pairs(node.ThemeOverrides) do
        if typeof(v) == "Color3" then
            data.ThemeOverrides[k] = {_t = "Color3", r = v.R, g = v.G, b = v.B}
        else
            data.ThemeOverrides[k] = v
        end
    end
    for _, child in ipairs(node.Children) do
        table.insert(data.Children, self:serialize(child))
    end
    return data
end

function TreeModel:deserialize(data)
    local node = {
        Type = data.Type,
        Name = data.Name,
        Properties = {},
        ThemeOverrides = {},
        Children = {},
    }
    for k, v in pairs(data.Properties) do
        if type(v) == "table" and v._t then
            if v._t == "UDim2" then
                node.Properties[k] = UDim2.new(v.sx, v.ox, v.sy, v.oy)
            elseif v._t == "Color3" then
                node.Properties[k] = Color3.new(v.r, v.g, v.b)
            elseif v._t == "Vector2" then
                node.Properties[k] = Vector2.new(v.x, v.y)
            elseif v._t == "Enum" then
                node.Properties[k] = Enum[v.enum][v.value]
            end
        else
            node.Properties[k] = v
        end
    end
    for k, v in pairs(data.ThemeOverrides) do
        if type(v) == "table" and v._t then
            if v._t == "Color3" then
                node.ThemeOverrides[k] = Color3.new(v.r, v.g, v.b)
            end
        else
            node.ThemeOverrides[k] = v
        end
    end
    for _, childData in ipairs(data.Children) do
        table.insert(node.Children, self:deserialize(childData))
    end
    return node
end

function TreeModel:loadTree(treeData)
    self:_pushUndo()
    self.root = self:deserialize(treeData)
    self.selectedNode = self.root
    self:_notify()
end

function TreeModel:clear()
    self:_pushUndo()
    self.root = self:createNode("ScreenGui", "Root")
    self.selectedNode = self.root
    self:_notify()
end

return TreeModel
```

- [ ] **Step 2: Manual test in Studio**

In the Studio command bar, test the module:

```lua
local TreeModel = require(path.to.TreeModel)
local tree = TreeModel.new()
local frame = tree:addChild(tree.root, "Frame", "MainFrame", {
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(50, 50, 50),
})
local btn = tree:addChild(frame, "TextButton", "MyButton", {
    Size = UDim2.new(0, 200, 0, 50),
    Text = "Click Me",
})
print(#tree.root.Children) -- expect: 1
print(#frame.Children) -- expect: 1
print(tree:undo()) -- expect: true
print(#frame.Children) -- expect: 0
local serialized = tree:serialize(tree.root)
print(type(serialized)) -- expect: table
```

- [ ] **Step 3: Commit**

```bash
git add RobloxUIBuilder/Modules/TreeModel.lua
git commit -m "feat: add tree data model with CRUD, undo, and serialization"
```

---

### Task 3: Theme Engine

**Files:**
- Create: `RobloxUIBuilder/Modules/ThemeEngine.lua`

Defines preset themes, merges theme defaults with per-node overrides, and provides bulk operations.

- [ ] **Step 1: Create ThemeEngine module**

Create `RobloxUIBuilder/Modules/ThemeEngine.lua`:

```lua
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

-- Apply theme to a node's resolved properties
-- Returns a table of property values with theme + node overrides merged
function ThemeEngine:resolveNodeProperties(node)
    local theme = self:getActiveTheme()
    local resolved = {}

    -- Copy base properties from node
    for k, v in pairs(node.Properties) do
        resolved[k] = v
    end

    -- Apply theme defaults based on node type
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

    -- Apply node-level theme overrides (highest priority)
    for k, v in pairs(node.ThemeOverrides) do
        resolved[k] = v
    end

    return resolved
end

-- Bulk: apply a property value to all nodes of a given type in the tree
function ThemeEngine:bulkApplyOverride(rootNode, targetType, property, value)
    if rootNode.Type == targetType then
        rootNode.ThemeOverrides[property] = value
    end
    for _, child in ipairs(rootNode.Children) do
        self:bulkApplyOverride(child, targetType, property, value)
    end
end

return ThemeEngine
```

- [ ] **Step 2: Manual test in Studio**

```lua
local ThemeEngine = require(path.to.ThemeEngine)
local engine = ThemeEngine.new()
print(engine.currentPreset) -- expect: "Dark"
local theme = engine:getActiveTheme()
print(theme.AccentColor) -- expect: 0, 170, 255 (Color3)
engine:setOverride("AccentColor", Color3.fromRGB(255, 0, 0))
theme = engine:getActiveTheme()
print(theme.AccentColor) -- expect: 255, 0, 0
engine:setPreset("SciFi")
theme = engine:getActiveTheme()
print(theme.Font) -- expect: Enum.Font.Code
```

- [ ] **Step 3: Commit**

```bash
git add RobloxUIBuilder/Modules/ThemeEngine.lua
git commit -m "feat: add theme engine with 8 presets, overrides, and bulk operations"
```

---

### Task 4: Component Builder (Palette Definitions and Defaults)

**Files:**
- Create: `RobloxUIBuilder/Modules/ComponentBuilder.lua`

Defines all available components, their default properties, tooltips, and property metadata.

- [ ] **Step 1: Create ComponentBuilder module**

Create `RobloxUIBuilder/Modules/ComponentBuilder.lua`:

```lua
-- ComponentBuilder.lua
-- Component palette definitions, defaults, tooltips, and property metadata

local ComponentBuilder = {}

-- Component categories and their members
ComponentBuilder.CATEGORIES = {
    {
        Name = "Layout",
        Components = {"Frame", "ScrollingFrame", "CanvasGroup"},
    },
    {
        Name = "Text",
        Components = {"TextLabel", "TextButton", "TextBox"},
    },
    {
        Name = "Images",
        Components = {"ImageLabel", "ImageButton"},
    },
    {
        Name = "Constraints",
        Components = {"UIListLayout", "UIGridLayout", "UIPadding", "UIAspectRatioConstraint"},
    },
    {
        Name = "Effects",
        Components = {"UICorner", "UIStroke", "UIGradient"},
    },
}

-- Tooltip for each component
ComponentBuilder.TOOLTIPS = {
    Frame = "A basic rectangular container for grouping UI elements",
    ScrollingFrame = "A scrollable container for content that exceeds the visible area",
    CanvasGroup = "Groups children and applies transparency/effects to all at once",
    TextLabel = "Displays non-interactive text",
    TextButton = "A clickable button with text",
    TextBox = "A text input field the player can type into",
    ImageLabel = "Displays an image (non-interactive)",
    ImageButton = "A clickable button that displays an image",
    UIListLayout = "Arranges sibling elements in a row or column",
    UIGridLayout = "Arranges sibling elements in a grid",
    UIPadding = "Adds inner padding to the parent element",
    UIAspectRatioConstraint = "Maintains a fixed width-to-height ratio",
    UICorner = "Rounds the corners of the parent element",
    UIStroke = "Adds a border/outline to the parent element",
    UIGradient = "Applies a color gradient to the parent element",
}

-- Default properties for each component type
ComponentBuilder.DEFAULTS = {
    Frame = {
        Size = UDim2.new(0, 200, 0, 150),
        BackgroundColor3 = Color3.fromRGB(50, 50, 50),
        BorderSizePixel = 0,
    },
    ScrollingFrame = {
        Size = UDim2.new(0, 200, 0, 300),
        BackgroundColor3 = Color3.fromRGB(40, 40, 40),
        BorderSizePixel = 0,
        ScrollBarThickness = 6,
        CanvasSize = UDim2.new(0, 0, 0, 600),
    },
    CanvasGroup = {
        Size = UDim2.new(0, 200, 0, 200),
        BackgroundColor3 = Color3.fromRGB(50, 50, 50),
        BorderSizePixel = 0,
    },
    TextLabel = {
        Size = UDim2.new(0, 200, 0, 40),
        Text = "Label",
        TextColor3 = Color3.fromRGB(230, 230, 230),
        TextSize = 16,
        Font = Enum.Font.Gotham,
        BackgroundTransparency = 1,
    },
    TextButton = {
        Size = UDim2.new(0, 150, 0, 40),
        Text = "Button",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 16,
        Font = Enum.Font.GothamBold,
        BackgroundColor3 = Color3.fromRGB(0, 170, 255),
        BorderSizePixel = 0,
    },
    TextBox = {
        Size = UDim2.new(0, 200, 0, 36),
        Text = "",
        PlaceholderText = "Type here...",
        TextColor3 = Color3.fromRGB(230, 230, 230),
        TextSize = 14,
        Font = Enum.Font.Gotham,
        BackgroundColor3 = Color3.fromRGB(35, 35, 35),
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
    },
    ImageLabel = {
        Size = UDim2.new(0, 100, 0, 100),
        BackgroundTransparency = 1,
        Image = "",
        ScaleType = Enum.ScaleType.Fit,
    },
    ImageButton = {
        Size = UDim2.new(0, 100, 0, 100),
        BackgroundTransparency = 1,
        Image = "",
        ScaleType = Enum.ScaleType.Fit,
    },
    UIListLayout = {
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
    },
    UIGridLayout = {
        CellSize = UDim2.new(0, 80, 0, 80),
        CellPadding = UDim2.new(0, 4, 0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
    },
    UIPadding = {
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
    },
    UIAspectRatioConstraint = {
        AspectRatio = 1,
    },
    UICorner = {
        CornerRadius = UDim.new(0, 8),
    },
    UIStroke = {
        Color = Color3.fromRGB(60, 60, 60),
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    },
    UIGradient = {
        Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 150, 150)),
        Rotation = 90,
    },
}

-- Property help text for the "?" tooltips
ComponentBuilder.PROPERTY_HELP = {
    Size = "Width and height of the element (Scale + Offset)",
    Position = "Where the element is placed relative to its parent",
    AnchorPoint = "The pivot point for positioning (0-1 for X and Y)",
    BackgroundColor3 = "The fill color of the element",
    BackgroundTransparency = "0 = fully visible, 1 = fully transparent",
    BorderSizePixel = "Pixel width of the border (0 to hide)",
    Text = "The displayed text content",
    TextColor3 = "Color of the text",
    TextSize = "Font size in pixels",
    Font = "The font family used for text",
    PlaceholderText = "Gray text shown when the input is empty",
    Image = "The Roblox asset ID for the image (e.g. rbxassetid://123456)",
    ScaleType = "How the image scales: Fit, Crop, Stretch, Slice, or Tile",
    ScrollBarThickness = "Width of the scroll bar in pixels",
    CanvasSize = "The total scrollable area size",
    FillDirection = "Horizontal or Vertical arrangement",
    SortOrder = "How children are ordered in the layout",
    Padding = "Space between each child element",
    CellSize = "Width and height of each grid cell",
    CellPadding = "Space between grid cells",
    CornerRadius = "How rounded the corners are",
    Thickness = "Width of the stroke in pixels",
    Color = "The stroke or gradient color",
    AspectRatio = "Width divided by height (e.g. 1.0 = square, 1.78 = 16:9)",
    Rotation = "Angle of the gradient in degrees",
}

-- Get default properties for a component type (returns a deep copy)
function ComponentBuilder.getDefaults(componentType)
    local defaults = ComponentBuilder.DEFAULTS[componentType]
    if not defaults then
        return {}
    end
    local copy = {}
    for k, v in pairs(defaults) do
        copy[k] = v
    end
    return copy
end

-- Get tooltip for a component type
function ComponentBuilder.getTooltip(componentType)
    return ComponentBuilder.TOOLTIPS[componentType] or "No description available"
end

-- Get help text for a property
function ComponentBuilder.getPropertyHelp(propertyName)
    return ComponentBuilder.PROPERTY_HELP[propertyName] or "No description available"
end

return ComponentBuilder
```

- [ ] **Step 2: Manual test in Studio**

```lua
local CB = require(path.to.ComponentBuilder)
print(#CB.CATEGORIES) -- expect: 5
print(CB.getTooltip("TextButton")) -- expect: "A clickable button with text"
local defaults = CB.getDefaults("TextButton")
print(defaults.Text) -- expect: "Button"
print(CB.getPropertyHelp("Size")) -- expect: "Width and height..."
```

- [ ] **Step 3: Commit**

```bash
git add RobloxUIBuilder/Modules/ComponentBuilder.lua
git commit -m "feat: add component palette definitions with defaults and tooltips"
```

---

### Task 5: Template Manager

**Files:**
- Create: `RobloxUIBuilder/Modules/TemplateManager.lua`

Hardcoded template tree definitions for each category.

- [ ] **Step 1: Create TemplateManager module**

Create `RobloxUIBuilder/Modules/TemplateManager.lua`:

```lua
-- TemplateManager.lua
-- Pre-built UI template definitions

local TemplateManager = {}

-- Each template is a serialized tree (same format as TreeModel:serialize output)
-- Using raw tables so they can be deserialized by TreeModel:deserialize

local TEMPLATES = {
    -- MENUS
    {
        Category = "Menus",
        Name = "Main Menu",
        Description = "Title, play button, settings, and quit",
        Tree = {
            Type = "Frame", Name = "MainMenu",
            Properties = {
                Size = {_t = "UDim2", sx = 1, ox = 0, sy = 1, oy = 0},
                BackgroundColor3 = {_t = "Color3", r = 0.1, g = 0.1, b = 0.1},
                BorderSizePixel = 0,
            },
            ThemeOverrides = {},
            Children = {
                {
                    Type = "TextLabel", Name = "Title",
                    Properties = {
                        Size = {_t = "UDim2", sx = 0.6, ox = 0, sy = 0, oy = 60},
                        Position = {_t = "UDim2", sx = 0.2, ox = 0, sy = 0.1, oy = 0},
                        Text = "Game Title",
                        TextSize = 36,
                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                        BackgroundTransparency = 1,
                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                    },
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "Frame", Name = "ButtonContainer",
                    Properties = {
                        Size = {_t = "UDim2", sx = 0.3, ox = 0, sy = 0.4, oy = 0},
                        Position = {_t = "UDim2", sx = 0.35, ox = 0, sy = 0.35, oy = 0},
                        BackgroundTransparency = 1,
                    },
                    ThemeOverrides = {}, Children = {
                        {
                            Type = "UIListLayout", Name = "Layout",
                            Properties = {
                                FillDirection = {_t = "Enum", enum = "FillDirection", value = "Vertical"},
                                HorizontalAlignment = {_t = "Enum", enum = "HorizontalAlignment", value = "Center"},
                                Padding = {_t = "UDim2", sx = 0, ox = 12, sy = 0, oy = 12},
                                SortOrder = {_t = "Enum", enum = "SortOrder", value = "LayoutOrder"},
                            },
                            ThemeOverrides = {}, Children = {},
                        },
                        {
                            Type = "TextButton", Name = "PlayButton",
                            Properties = {
                                Size = {_t = "UDim2", sx = 1, ox = 0, sy = 0, oy = 50},
                                Text = "Play", TextSize = 20,
                                Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                                BackgroundColor3 = {_t = "Color3", r = 0, g = 0.67, b = 1},
                                TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                                BorderSizePixel = 0,
                            },
                            ThemeOverrides = {}, Children = {},
                        },
                        {
                            Type = "TextButton", Name = "SettingsButton",
                            Properties = {
                                Size = {_t = "UDim2", sx = 1, ox = 0, sy = 0, oy = 50},
                                Text = "Settings", TextSize = 20,
                                Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                                BackgroundColor3 = {_t = "Color3", r = 0.2, g = 0.2, b = 0.2},
                                TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                                BorderSizePixel = 0,
                            },
                            ThemeOverrides = {}, Children = {},
                        },
                        {
                            Type = "TextButton", Name = "QuitButton",
                            Properties = {
                                Size = {_t = "UDim2", sx = 1, ox = 0, sy = 0, oy = 50},
                                Text = "Quit", TextSize = 20,
                                Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                                BackgroundColor3 = {_t = "Color3", r = 0.7, g = 0.15, b = 0.15},
                                TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                                BorderSizePixel = 0,
                            },
                            ThemeOverrides = {}, Children = {},
                        },
                    },
                },
            },
        },
    },

    -- HUD
    {
        Category = "HUD",
        Name = "Health Bar",
        Description = "Horizontal health bar with label",
        Tree = {
            Type = "Frame", Name = "HealthBar",
            Properties = {
                Size = {_t = "UDim2", sx = 0, ox = 250, sy = 0, oy = 30},
                Position = {_t = "UDim2", sx = 0, ox = 20, sy = 0, oy = 20},
                BackgroundColor3 = {_t = "Color3", r = 0.15, g = 0.15, b = 0.15},
                BorderSizePixel = 0,
            },
            ThemeOverrides = {}, Children = {
                {
                    Type = "UICorner", Name = "Corner",
                    Properties = {CornerRadius = {_t = "UDim2", sx = 0, ox = 6, sy = 0, oy = 6}},
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "Frame", Name = "Fill",
                    Properties = {
                        Size = {_t = "UDim2", sx = 0.75, ox = 0, sy = 1, oy = 0},
                        BackgroundColor3 = {_t = "Color3", r = 0.2, g = 0.8, b = 0.2},
                        BorderSizePixel = 0,
                    },
                    ThemeOverrides = {}, Children = {
                        {
                            Type = "UICorner", Name = "Corner",
                            Properties = {CornerRadius = {_t = "UDim2", sx = 0, ox = 6, sy = 0, oy = 6}},
                            ThemeOverrides = {}, Children = {},
                        },
                    },
                },
                {
                    Type = "TextLabel", Name = "Label",
                    Properties = {
                        Size = {_t = "UDim2", sx = 1, ox = 0, sy = 1, oy = 0},
                        Text = "75 / 100", TextSize = 14,
                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                        BackgroundTransparency = 1,
                    },
                    ThemeOverrides = {}, Children = {},
                },
            },
        },
    },

    -- SHOPS
    {
        Category = "Shops",
        Name = "Item Shop",
        Description = "Grid shop with item cards and buy buttons",
        Tree = {
            Type = "Frame", Name = "ItemShop",
            Properties = {
                Size = {_t = "UDim2", sx = 0, ox = 500, sy = 0, oy = 400},
                Position = {_t = "UDim2", sx = 0.5, ox = -250, sy = 0.5, oy = -200},
                BackgroundColor3 = {_t = "Color3", r = 0.12, g = 0.12, b = 0.12},
                BorderSizePixel = 0,
            },
            ThemeOverrides = {}, Children = {
                {
                    Type = "UICorner", Name = "Corner",
                    Properties = {CornerRadius = {_t = "UDim2", sx = 0, ox = 10, sy = 0, oy = 10}},
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "TextLabel", Name = "Title",
                    Properties = {
                        Size = {_t = "UDim2", sx = 1, ox = 0, sy = 0, oy = 50},
                        Text = "Shop", TextSize = 24,
                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                        BackgroundColor3 = {_t = "Color3", r = 0.15, g = 0.15, b = 0.15},
                        BorderSizePixel = 0,
                    },
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "TextButton", Name = "CloseButton",
                    Properties = {
                        Size = {_t = "UDim2", sx = 0, ox = 30, sy = 0, oy = 30},
                        Position = {_t = "UDim2", sx = 1, ox = -40, sy = 0, oy = 10},
                        Text = "X", TextSize = 18,
                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                        BackgroundColor3 = {_t = "Color3", r = 0.7, g = 0.15, b = 0.15},
                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                        BorderSizePixel = 0,
                    },
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "ScrollingFrame", Name = "ItemGrid",
                    Properties = {
                        Size = {_t = "UDim2", sx = 1, ox = -20, sy = 1, oy = -60},
                        Position = {_t = "UDim2", sx = 0, ox = 10, sy = 0, oy = 55},
                        BackgroundTransparency = 1,
                        ScrollBarThickness = 4,
                        CanvasSize = {_t = "UDim2", sx = 0, ox = 0, sy = 0, oy = 600},
                        BorderSizePixel = 0,
                    },
                    ThemeOverrides = {}, Children = {
                        {
                            Type = "UIGridLayout", Name = "Grid",
                            Properties = {
                                CellSize = {_t = "UDim2", sx = 0, ox = 110, sy = 0, oy = 140},
                                CellPadding = {_t = "UDim2", sx = 0, ox = 10, sy = 0, oy = 10},
                                SortOrder = {_t = "Enum", enum = "SortOrder", value = "LayoutOrder"},
                            },
                            ThemeOverrides = {}, Children = {},
                        },
                        {
                            Type = "Frame", Name = "ItemCard",
                            Properties = {
                                Size = {_t = "UDim2", sx = 0, ox = 110, sy = 0, oy = 140},
                                BackgroundColor3 = {_t = "Color3", r = 0.18, g = 0.18, b = 0.18},
                                BorderSizePixel = 0,
                            },
                            ThemeOverrides = {}, Children = {
                                {
                                    Type = "UICorner", Name = "Corner",
                                    Properties = {CornerRadius = {_t = "UDim2", sx = 0, ox = 8, sy = 0, oy = 8}},
                                    ThemeOverrides = {}, Children = {},
                                },
                                {
                                    Type = "ImageLabel", Name = "Icon",
                                    Properties = {
                                        Size = {_t = "UDim2", sx = 1, ox = -16, sy = 0, oy = 70},
                                        Position = {_t = "UDim2", sx = 0, ox = 8, sy = 0, oy = 8},
                                        BackgroundColor3 = {_t = "Color3", r = 0.25, g = 0.25, b = 0.25},
                                        BorderSizePixel = 0,
                                        Image = "",
                                    },
                                    ThemeOverrides = {}, Children = {},
                                },
                                {
                                    Type = "TextLabel", Name = "ItemName",
                                    Properties = {
                                        Size = {_t = "UDim2", sx = 1, ox = 0, sy = 0, oy = 20},
                                        Position = {_t = "UDim2", sx = 0, ox = 0, sy = 0, oy = 82},
                                        Text = "Item Name", TextSize = 12,
                                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                                        BackgroundTransparency = 1,
                                    },
                                    ThemeOverrides = {}, Children = {},
                                },
                                {
                                    Type = "TextButton", Name = "BuyButton",
                                    Properties = {
                                        Size = {_t = "UDim2", sx = 1, ox = -16, sy = 0, oy = 28},
                                        Position = {_t = "UDim2", sx = 0, ox = 8, sy = 1, oy = -34},
                                        Text = "100 Coins", TextSize = 12,
                                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                                        BackgroundColor3 = {_t = "Color3", r = 0, g = 0.67, b = 1},
                                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                                        BorderSizePixel = 0,
                                    },
                                    ThemeOverrides = {}, Children = {},
                                },
                            },
                        },
                    },
                },
            },
        },
    },

    -- INVENTORY
    {
        Category = "Inventory",
        Name = "Grid Inventory",
        Description = "Scrollable grid of inventory slots",
        Tree = {
            Type = "Frame", Name = "Inventory",
            Properties = {
                Size = {_t = "UDim2", sx = 0, ox = 400, sy = 0, oy = 350},
                Position = {_t = "UDim2", sx = 0.5, ox = -200, sy = 0.5, oy = -175},
                BackgroundColor3 = {_t = "Color3", r = 0.12, g = 0.12, b = 0.12},
                BorderSizePixel = 0,
            },
            ThemeOverrides = {}, Children = {
                {
                    Type = "UICorner", Name = "Corner",
                    Properties = {CornerRadius = {_t = "UDim2", sx = 0, ox = 10, sy = 0, oy = 10}},
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "TextLabel", Name = "Title",
                    Properties = {
                        Size = {_t = "UDim2", sx = 1, ox = 0, sy = 0, oy = 44},
                        Text = "Inventory", TextSize = 22,
                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                        BackgroundColor3 = {_t = "Color3", r = 0.15, g = 0.15, b = 0.15},
                        BorderSizePixel = 0,
                    },
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "ScrollingFrame", Name = "SlotGrid",
                    Properties = {
                        Size = {_t = "UDim2", sx = 1, ox = -20, sy = 1, oy = -54},
                        Position = {_t = "UDim2", sx = 0, ox = 10, sy = 0, oy = 48},
                        BackgroundTransparency = 1,
                        ScrollBarThickness = 4,
                        CanvasSize = {_t = "UDim2", sx = 0, ox = 0, sy = 0, oy = 400},
                        BorderSizePixel = 0,
                    },
                    ThemeOverrides = {}, Children = {
                        {
                            Type = "UIGridLayout", Name = "Grid",
                            Properties = {
                                CellSize = {_t = "UDim2", sx = 0, ox = 64, sy = 0, oy = 64},
                                CellPadding = {_t = "UDim2", sx = 0, ox = 6, sy = 0, oy = 6},
                                SortOrder = {_t = "Enum", enum = "SortOrder", value = "LayoutOrder"},
                            },
                            ThemeOverrides = {}, Children = {},
                        },
                        {
                            Type = "Frame", Name = "Slot",
                            Properties = {
                                Size = {_t = "UDim2", sx = 0, ox = 64, sy = 0, oy = 64},
                                BackgroundColor3 = {_t = "Color3", r = 0.2, g = 0.2, b = 0.2},
                                BorderSizePixel = 0,
                            },
                            ThemeOverrides = {}, Children = {
                                {
                                    Type = "UICorner", Name = "Corner",
                                    Properties = {CornerRadius = {_t = "UDim2", sx = 0, ox = 6, sy = 0, oy = 6}},
                                    ThemeOverrides = {}, Children = {},
                                },
                                {
                                    Type = "ImageLabel", Name = "Icon",
                                    Properties = {
                                        Size = {_t = "UDim2", sx = 1, ox = -8, sy = 1, oy = -8},
                                        Position = {_t = "UDim2", sx = 0, ox = 4, sy = 0, oy = 4},
                                        BackgroundTransparency = 1,
                                        Image = "",
                                    },
                                    ThemeOverrides = {}, Children = {},
                                },
                            },
                        },
                    },
                },
            },
        },
    },

    -- SOCIAL
    {
        Category = "Social",
        Name = "Leaderboard",
        Description = "Player ranking list with scores",
        Tree = {
            Type = "Frame", Name = "Leaderboard",
            Properties = {
                Size = {_t = "UDim2", sx = 0, ox = 220, sy = 0, oy = 300},
                Position = {_t = "UDim2", sx = 1, ox = -230, sy = 0, oy = 10},
                BackgroundColor3 = {_t = "Color3", r = 0.1, g = 0.1, b = 0.1},
                BorderSizePixel = 0,
            },
            ThemeOverrides = {}, Children = {
                {
                    Type = "UICorner", Name = "Corner",
                    Properties = {CornerRadius = {_t = "UDim2", sx = 0, ox = 8, sy = 0, oy = 8}},
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "TextLabel", Name = "Title",
                    Properties = {
                        Size = {_t = "UDim2", sx = 1, ox = 0, sy = 0, oy = 36},
                        Text = "Leaderboard", TextSize = 16,
                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                        BackgroundColor3 = {_t = "Color3", r = 0.15, g = 0.15, b = 0.15},
                        BorderSizePixel = 0,
                    },
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "ScrollingFrame", Name = "PlayerList",
                    Properties = {
                        Size = {_t = "UDim2", sx = 1, ox = 0, sy = 1, oy = -40},
                        Position = {_t = "UDim2", sx = 0, ox = 0, sy = 0, oy = 38},
                        BackgroundTransparency = 1,
                        ScrollBarThickness = 4,
                        CanvasSize = {_t = "UDim2", sx = 0, ox = 0, sy = 0, oy = 400},
                        BorderSizePixel = 0,
                    },
                    ThemeOverrides = {}, Children = {
                        {
                            Type = "UIListLayout", Name = "Layout",
                            Properties = {
                                FillDirection = {_t = "Enum", enum = "FillDirection", value = "Vertical"},
                                Padding = {_t = "UDim2", sx = 0, ox = 2, sy = 0, oy = 2},
                                SortOrder = {_t = "Enum", enum = "SortOrder", value = "LayoutOrder"},
                            },
                            ThemeOverrides = {}, Children = {},
                        },
                        {
                            Type = "Frame", Name = "PlayerRow",
                            Properties = {
                                Size = {_t = "UDim2", sx = 1, ox = 0, sy = 0, oy = 32},
                                BackgroundColor3 = {_t = "Color3", r = 0.15, g = 0.15, b = 0.15},
                                BorderSizePixel = 0,
                            },
                            ThemeOverrides = {}, Children = {
                                {
                                    Type = "TextLabel", Name = "Rank",
                                    Properties = {
                                        Size = {_t = "UDim2", sx = 0, ox = 30, sy = 1, oy = 0},
                                        Text = "#1", TextSize = 14,
                                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                                        TextColor3 = {_t = "Color3", r = 1, g = 0.85, b = 0},
                                        BackgroundTransparency = 1,
                                    },
                                    ThemeOverrides = {}, Children = {},
                                },
                                {
                                    Type = "TextLabel", Name = "PlayerName",
                                    Properties = {
                                        Size = {_t = "UDim2", sx = 1, ox = -80, sy = 1, oy = 0},
                                        Position = {_t = "UDim2", sx = 0, ox = 35, sy = 0, oy = 0},
                                        Text = "Player1", TextSize = 14,
                                        Font = {_t = "Enum", enum = "Font", value = "Gotham"},
                                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                                        BackgroundTransparency = 1,
                                    },
                                    ThemeOverrides = {}, Children = {},
                                },
                                {
                                    Type = "TextLabel", Name = "Score",
                                    Properties = {
                                        Size = {_t = "UDim2", sx = 0, ox = 50, sy = 1, oy = 0},
                                        Position = {_t = "UDim2", sx = 1, ox = -55, sy = 0, oy = 0},
                                        Text = "1,250", TextSize = 14,
                                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                                        TextColor3 = {_t = "Color3", r = 0, g = 0.67, b = 1},
                                        BackgroundTransparency = 1,
                                    },
                                    ThemeOverrides = {}, Children = {},
                                },
                            },
                        },
                    },
                },
            },
        },
    },

    -- DIALOGS
    {
        Category = "Dialogs",
        Name = "Confirmation Dialog",
        Description = "Yes/No confirmation popup",
        Tree = {
            Type = "Frame", Name = "ConfirmDialog",
            Properties = {
                Size = {_t = "UDim2", sx = 0, ox = 320, sy = 0, oy = 180},
                Position = {_t = "UDim2", sx = 0.5, ox = -160, sy = 0.5, oy = -90},
                BackgroundColor3 = {_t = "Color3", r = 0.15, g = 0.15, b = 0.15},
                BorderSizePixel = 0,
            },
            ThemeOverrides = {}, Children = {
                {
                    Type = "UICorner", Name = "Corner",
                    Properties = {CornerRadius = {_t = "UDim2", sx = 0, ox = 12, sy = 0, oy = 12}},
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "TextLabel", Name = "Title",
                    Properties = {
                        Size = {_t = "UDim2", sx = 1, ox = 0, sy = 0, oy = 40},
                        Text = "Are you sure?", TextSize = 20,
                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                        BackgroundTransparency = 1,
                    },
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "TextLabel", Name = "Message",
                    Properties = {
                        Size = {_t = "UDim2", sx = 1, ox = -40, sy = 0, oy = 50},
                        Position = {_t = "UDim2", sx = 0, ox = 20, sy = 0, oy = 45},
                        Text = "This action cannot be undone.",
                        TextSize = 14, TextWrapped = true,
                        Font = {_t = "Enum", enum = "Font", value = "Gotham"},
                        TextColor3 = {_t = "Color3", r = 0.7, g = 0.7, b = 0.7},
                        BackgroundTransparency = 1,
                    },
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "TextButton", Name = "ConfirmButton",
                    Properties = {
                        Size = {_t = "UDim2", sx = 0, ox = 120, sy = 0, oy = 40},
                        Position = {_t = "UDim2", sx = 0.5, ox = -130, sy = 1, oy = -55},
                        Text = "Yes", TextSize = 16,
                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                        BackgroundColor3 = {_t = "Color3", r = 0, g = 0.67, b = 1},
                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                        BorderSizePixel = 0,
                    },
                    ThemeOverrides = {}, Children = {},
                },
                {
                    Type = "TextButton", Name = "CancelButton",
                    Properties = {
                        Size = {_t = "UDim2", sx = 0, ox = 120, sy = 0, oy = 40},
                        Position = {_t = "UDim2", sx = 0.5, ox = 10, sy = 1, oy = -55},
                        Text = "No", TextSize = 16,
                        Font = {_t = "Enum", enum = "Font", value = "GothamBold"},
                        BackgroundColor3 = {_t = "Color3", r = 0.3, g = 0.3, b = 0.3},
                        TextColor3 = {_t = "Color3", r = 1, g = 1, b = 1},
                        BorderSizePixel = 0,
                    },
                    ThemeOverrides = {}, Children = {},
                },
            },
        },
    },
}

function TemplateManager.getAll()
    return TEMPLATES
end

function TemplateManager.getCategories()
    local categories = {}
    local seen = {}
    for _, template in ipairs(TEMPLATES) do
        if not seen[template.Category] then
            seen[template.Category] = true
            table.insert(categories, template.Category)
        end
    end
    return categories
end

function TemplateManager.getByCategory(category)
    local results = {}
    for _, template in ipairs(TEMPLATES) do
        if template.Category == category then
            table.insert(results, template)
        end
    end
    return results
end

function TemplateManager.getByName(name)
    for _, template in ipairs(TEMPLATES) do
        if template.Name == name then
            return template
        end
    end
    return nil
end

-- Validate all templates at load time
function TemplateManager.validateAll()
    local valid = {}
    for _, template in ipairs(TEMPLATES) do
        if template.Name and template.Category and template.Tree
            and template.Tree.Type and template.Tree.Children then
            table.insert(valid, template)
        else
            warn("[UIBuilder] Skipping malformed template: " .. tostring(template.Name))
        end
    end
    return valid
end

return TemplateManager
```

- [ ] **Step 2: Manual test in Studio**

```lua
local TM = require(path.to.TemplateManager)
local cats = TM.getCategories()
print(#cats) -- expect: 5+ categories
local menus = TM.getByCategory("Menus")
print(#menus) -- expect: 1
print(menus[1].Name) -- expect: "Main Menu"
local shop = TM.getByName("Item Shop")
print(shop.Tree.Type) -- expect: "Frame"
local valid = TM.validateAll()
print(#valid) -- expect: same as total templates
```

- [ ] **Step 3: Commit**

```bash
git add RobloxUIBuilder/Modules/TemplateManager.lua
git commit -m "feat: add template manager with 6 pre-built UI templates"
```

---

### Task 6: Script Templates

**Files:**
- Create: `RobloxUIBuilder/Modules/ScriptTemplates.lua`

Copyable Lua script snippets organized by template category.

- [ ] **Step 1: Create ScriptTemplates module**

Create `RobloxUIBuilder/Modules/ScriptTemplates.lua`:

```lua
-- ScriptTemplates.lua
-- Copyable script snippet library for each UI category

local ScriptTemplates = {}

local TEMPLATES = {
    {
        Category = "Shop",
        Name = "Purchase Handler",
        Description = "Handles buying an item when the buy button is clicked",
        Script = [[-- Purchase Handler
-- Place in a LocalScript inside StarterPlayerScripts or StarterGui

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local buyEvent = ReplicatedStorage:WaitForChild("BuyItemEvent") -- Create a RemoteEvent

local function onBuyClicked(itemName, price)
    buyEvent:FireServer(itemName, price)
end

-- Connect to your buy button:
-- buyButton.MouseButton1Click:Connect(function()
--     onBuyClicked("Sword", 100)
-- end)
]],
    },
    {
        Category = "Shop",
        Name = "Currency Display",
        Description = "Updates a label to show the player's currency",
        Script = [[-- Currency Display
-- Place in a LocalScript inside the ScreenGui

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local leaderstats = player:WaitForChild("leaderstats")
local coins = leaderstats:WaitForChild("Coins")

local currencyLabel = script.Parent:WaitForChild("CurrencyLabel") -- Adjust path

local function updateDisplay()
    currencyLabel.Text = tostring(coins.Value) .. " Coins"
end

coins.Changed:Connect(updateDisplay)
updateDisplay()
]],
    },
    {
        Category = "Inventory",
        Name = "Grid Population",
        Description = "Populates inventory slots from player data",
        Script = [[-- Inventory Grid Population
-- Place in a LocalScript inside the ScreenGui

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local slotGrid = script.Parent:WaitForChild("SlotGrid") -- Adjust path
local slotTemplate = slotGrid:WaitForChild("Slot") -- Template slot to clone
slotTemplate.Visible = false

local function populateInventory(items)
    -- Clear existing slots (except template)
    for _, child in ipairs(slotGrid:GetChildren()) do
        if child:IsA("Frame") and child ~= slotTemplate then
            child:Destroy()
        end
    end

    for i, item in ipairs(items) do
        local slot = slotTemplate:Clone()
        slot.Name = "Slot_" .. i
        slot.Visible = true
        slot.LayoutOrder = i
        local icon = slot:FindFirstChild("Icon")
        if icon and item.ImageId then
            icon.Image = item.ImageId
        end
        slot.Parent = slotGrid
    end
end

-- Example usage:
-- populateInventory({
--     {Name = "Sword", ImageId = "rbxassetid://123456"},
--     {Name = "Shield", ImageId = "rbxassetid://654321"},
-- })
]],
    },
    {
        Category = "Inventory",
        Name = "Item Selection",
        Description = "Handles clicking on an inventory slot",
        Script = [[-- Item Selection
-- Place in a LocalScript inside the ScreenGui

local selectedSlot = nil
local selectionHighlight = Color3.fromRGB(0, 170, 255)
local defaultColor = Color3.fromRGB(51, 51, 51)

local function selectSlot(slot)
    if selectedSlot then
        selectedSlot.BackgroundColor3 = defaultColor
    end
    selectedSlot = slot
    slot.BackgroundColor3 = selectionHighlight
    -- Do something with the selected item
    print("Selected: " .. slot.Name)
end

-- Connect to each slot:
-- for _, slot in ipairs(slotGrid:GetChildren()) do
--     if slot:IsA("Frame") and slot.Name ~= "Slot" then
--         slot.InputBegan:Connect(function(input)
--             if input.UserInputType == Enum.UserInputType.MouseButton1 then
--                 selectSlot(slot)
--             end
--         end)
--     end
-- end
]],
    },
    {
        Category = "Menu",
        Name = "Button Navigation",
        Description = "Handles menu button clicks to switch screens",
        Script = [[-- Button Navigation
-- Place in a LocalScript inside the ScreenGui

local screenGui = script.Parent
local mainMenu = screenGui:WaitForChild("MainMenu") -- Adjust paths
-- local settingsMenu = screenGui:WaitForChild("SettingsMenu")

local function showScreen(screenName)
    for _, child in ipairs(screenGui:GetChildren()) do
        if child:IsA("Frame") then
            child.Visible = (child.Name == screenName)
        end
    end
end

-- Connect buttons:
-- mainMenu.ButtonContainer.PlayButton.MouseButton1Click:Connect(function()
--     showScreen("GameHUD")
-- end)
-- mainMenu.ButtonContainer.SettingsButton.MouseButton1Click:Connect(function()
--     showScreen("SettingsMenu")
-- end)
]],
    },
    {
        Category = "Menu",
        Name = "Settings Save/Load",
        Description = "Saves and loads player settings",
        Script = [[-- Settings Save/Load
-- Place in a LocalScript inside StarterPlayerScripts

local Players = game:GetService("Players")
local player = Players.LocalPlayer

-- Simple settings table (use DataStoreService on server for persistence)
local settings = {
    MusicVolume = 0.5,
    SFXVolume = 0.8,
    GraphicsQuality = "Medium",
}

local function applySetting(key, value)
    settings[key] = value
    -- Apply the setting in-game, e.g.:
    -- if key == "MusicVolume" then
    --     workspace.Music.Volume = value
    -- end
end

local function getSettings()
    return settings
end

-- Connect to UI sliders/dropdowns as needed
]],
    },
    {
        Category = "HUD",
        Name = "Value Binding",
        Description = "Binds a UI element to a changing game value",
        Script = [[-- Value Binding (Health, Score, etc.)
-- Place in a LocalScript inside the ScreenGui

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

local healthBar = script.Parent:WaitForChild("HealthBar") -- Adjust path
local fill = healthBar:WaitForChild("Fill")
local label = healthBar:WaitForChild("Label")

local function updateHealth()
    local health = humanoid.Health
    local maxHealth = humanoid.MaxHealth
    local ratio = health / maxHealth
    fill.Size = UDim2.new(ratio, 0, 1, 0)
    label.Text = math.floor(health) .. " / " .. math.floor(maxHealth)
end

humanoid.HealthChanged:Connect(updateHealth)
updateHealth()

-- Reconnect on respawn
player.CharacterAdded:Connect(function(newCharacter)
    character = newCharacter
    humanoid = character:WaitForChild("Humanoid")
    humanoid.HealthChanged:Connect(updateHealth)
    updateHealth()
end)
]],
    },
    {
        Category = "HUD",
        Name = "Tween Animation",
        Description = "Animates UI elements with smooth transitions",
        Script = [[-- Tween Animation
-- Place in a LocalScript inside the ScreenGui

local TweenService = game:GetService("TweenService")

local function tweenProperty(guiObject, property, targetValue, duration)
    local tweenInfo = TweenInfo.new(
        duration or 0.3,
        Enum.EasingStyle.Quad,
        Enum.EasingDirection.Out
    )
    local tween = TweenService:Create(guiObject, tweenInfo, {[property] = targetValue})
    tween:Play()
    return tween
end

-- Examples:
-- tweenProperty(healthBar.Fill, "Size", UDim2.new(0.5, 0, 1, 0), 0.5)
-- tweenProperty(frame, "BackgroundTransparency", 1, 0.3)
-- tweenProperty(button, "BackgroundColor3", Color3.fromRGB(255, 0, 0), 0.2)
]],
    },
    {
        Category = "Dialog",
        Name = "Open/Close Toggle",
        Description = "Toggle a dialog open and closed with animation",
        Script = [[-- Dialog Open/Close Toggle
-- Place in a LocalScript inside the ScreenGui

local TweenService = game:GetService("TweenService")

local dialog = script.Parent:WaitForChild("ConfirmDialog") -- Adjust path
dialog.Visible = false

local function showDialog()
    dialog.Visible = true
    dialog.Size = UDim2.new(0, 0, 0, 0)
    dialog.Position = UDim2.new(0.5, 0, 0.5, 0)
    local tween = TweenService:Create(dialog, TweenInfo.new(0.25, Enum.EasingStyle.Back), {
        Size = UDim2.new(0, 320, 0, 180),
        Position = UDim2.new(0.5, -160, 0.5, -90),
    })
    tween:Play()
end

local function hideDialog()
    local tween = TweenService:Create(dialog, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
        Size = UDim2.new(0, 0, 0, 0),
        Position = UDim2.new(0.5, 0, 0.5, 0),
    })
    tween:Play()
    tween.Completed:Connect(function()
        dialog.Visible = false
    end)
end

-- Connect buttons:
-- openButton.MouseButton1Click:Connect(showDialog)
-- dialog.CancelButton.MouseButton1Click:Connect(hideDialog)
-- dialog.ConfirmButton.MouseButton1Click:Connect(function()
--     hideDialog()
--     -- Perform confirmed action here
-- end)
]],
    },
    {
        Category = "Dialog",
        Name = "Confirmation Callback",
        Description = "Reusable confirmation dialog with callbacks",
        Script = [[-- Confirmation Callback System
-- Place in a LocalScript inside the ScreenGui

local dialog = script.Parent:WaitForChild("ConfirmDialog") -- Adjust path
local confirmBtn = dialog:WaitForChild("ConfirmButton")
local cancelBtn = dialog:WaitForChild("CancelButton")
local messageLabel = dialog:WaitForChild("Message")

local currentCallback = nil

local function showConfirmation(message, onConfirm)
    messageLabel.Text = message
    currentCallback = onConfirm
    dialog.Visible = true
end

confirmBtn.MouseButton1Click:Connect(function()
    dialog.Visible = false
    if currentCallback then
        currentCallback()
        currentCallback = nil
    end
end)

cancelBtn.MouseButton1Click:Connect(function()
    dialog.Visible = false
    currentCallback = nil
end)

-- Usage:
-- showConfirmation("Delete this item?", function()
--     print("Item deleted!")
-- end)
]],
    },
}

function ScriptTemplates.getAll()
    return TEMPLATES
end

function ScriptTemplates.getByCategory(category)
    local results = {}
    for _, template in ipairs(TEMPLATES) do
        if template.Category == category then
            table.insert(results, template)
        end
    end
    return results
end

function ScriptTemplates.getCategories()
    local categories = {}
    local seen = {}
    for _, template in ipairs(TEMPLATES) do
        if not seen[template.Category] then
            seen[template.Category] = true
            table.insert(categories, template.Category)
        end
    end
    return categories
end

return ScriptTemplates
```

- [ ] **Step 2: Manual test in Studio**

```lua
local ST = require(path.to.ScriptTemplates)
local cats = ST.getCategories()
print(#cats) -- expect: 5
local shopScripts = ST.getByCategory("Shop")
print(#shopScripts) -- expect: 2
print(shopScripts[1].Name) -- expect: "Purchase Handler"
print(type(shopScripts[1].Script)) -- expect: "string"
```

- [ ] **Step 3: Commit**

```bash
git add RobloxUIBuilder/Modules/ScriptTemplates.lua
git commit -m "feat: add script template library with 10 copyable snippets"
```

---

### Task 7: Preview Renderer

**Files:**
- Create: `RobloxUIBuilder/Modules/PreviewRenderer.lua`

Renders the tree model into actual Roblox GUI instances for the preview area and for final placement.

- [ ] **Step 1: Create PreviewRenderer module**

Create `RobloxUIBuilder/Modules/PreviewRenderer.lua`:

```lua
-- PreviewRenderer.lua
-- Renders the tree model into Roblox GUI instances

local PreviewRenderer = {}
PreviewRenderer.__index = PreviewRenderer

function PreviewRenderer.new(themeEngine)
    local self = setmetatable({}, PreviewRenderer)
    self.themeEngine = themeEngine
    self._previewContainer = nil
    return self
end

function PreviewRenderer:setPreviewContainer(container)
    self._previewContainer = container
end

-- Create a single Roblox instance from a node + resolved properties
function PreviewRenderer:_createInstance(node, resolvedProps)
    local success, instance = pcall(function()
        return Instance.new(node.Type)
    end)
    if not success then
        warn("[UIBuilder] Could not create instance of type: " .. node.Type)
        return nil
    end

    instance.Name = node.Name

    for propName, value in pairs(resolvedProps) do
        pcall(function()
            instance[propName] = value
        end)
    end

    return instance
end

-- Recursively render a tree node and its children
function PreviewRenderer:_renderNode(node, parent)
    local resolvedProps = self.themeEngine:resolveNodeProperties(node)
    local instance = self:_createInstance(node, resolvedProps)
    if not instance then
        return nil
    end

    for _, childNode in ipairs(node.Children) do
        self:_renderNode(childNode, instance)
    end

    instance.Parent = parent
    return instance
end

-- Render the full tree into the preview container
function PreviewRenderer:renderPreview(rootNode)
    if not self._previewContainer then
        warn("[UIBuilder] No preview container set")
        return nil
    end

    -- Clear existing preview
    for _, child in ipairs(self._previewContainer:GetChildren()) do
        if not child:IsA("UIListLayout") and not child:IsA("UIGridLayout") then
            child:Destroy()
        end
    end

    -- Render each child of the root (root itself is the ScreenGui container)
    for _, childNode in ipairs(rootNode.Children) do
        self:_renderNode(childNode, self._previewContainer)
    end

    return self._previewContainer
end

-- Clear the preview
function PreviewRenderer:clearPreview()
    if not self._previewContainer then
        return
    end
    for _, child in ipairs(self._previewContainer:GetChildren()) do
        child:Destroy()
    end
end

return PreviewRenderer
```

- [ ] **Step 2: Manual test in Studio**

```lua
local ThemeEngine = require(path.to.ThemeEngine)
local PreviewRenderer = require(path.to.PreviewRenderer)
local TreeModel = require(path.to.TreeModel)

local engine = ThemeEngine.new()
local renderer = PreviewRenderer.new(engine)
local tree = TreeModel.new()

-- Create a test frame in a ScreenGui
local sg = Instance.new("ScreenGui", game.Players.LocalPlayer.PlayerGui)
renderer:setPreviewContainer(sg)

tree:addChild(tree.root, "Frame", "TestFrame", {
    Size = UDim2.new(0, 200, 0, 100),
    BackgroundColor3 = Color3.fromRGB(255, 0, 0),
})

renderer:renderPreview(tree.root)
-- Verify: a red Frame appears on screen
```

- [ ] **Step 3: Commit**

```bash
git add RobloxUIBuilder/Modules/PreviewRenderer.lua
git commit -m "feat: add preview renderer that converts tree model to GUI instances"
```

---

### Task 8: UI Factory (Final Placement)

**Files:**
- Create: `RobloxUIBuilder/Modules/UIFactory.lua`

Creates final Roblox GUI instances and places them in the chosen destination.

- [ ] **Step 1: Create UIFactory module**

Create `RobloxUIBuilder/Modules/UIFactory.lua`:

```lua
-- UIFactory.lua
-- Creates final Roblox GUI instances for placement in the game

local UIFactory = {}
UIFactory.__index = UIFactory

function UIFactory.new(themeEngine)
    local self = setmetatable({}, UIFactory)
    self.themeEngine = themeEngine
    return self
end

-- Recursively build real instances from the tree
function UIFactory:_buildNode(node)
    local resolvedProps = self.themeEngine:resolveNodeProperties(node)

    local success, instance = pcall(function()
        return Instance.new(node.Type)
    end)
    if not success then
        warn("[UIBuilder] Could not create instance: " .. node.Type)
        return nil
    end

    instance.Name = node.Name

    for propName, value in pairs(resolvedProps) do
        pcall(function()
            instance[propName] = value
        end)
    end

    for _, childNode in ipairs(node.Children) do
        local childInstance = self:_buildNode(childNode)
        if childInstance then
            childInstance.Parent = instance
        end
    end

    return instance
end

-- Place the built UI tree into a destination
-- destination: "StarterGui", "ScreenGui", "BillboardGui", "SurfaceGui"
-- target: the specific parent instance (required for ScreenGui/BillboardGui/SurfaceGui)
function UIFactory:placeInGame(rootNode, destination, target)
    local container

    if destination == "StarterGui" then
        container = Instance.new("ScreenGui")
        container.Name = "UIBuilder_" .. (rootNode.Children[1] and rootNode.Children[1].Name or "UI")
        container.ResetOnSpawn = false
        container.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        container.Parent = game:GetService("StarterGui")

    elseif destination == "ScreenGui" then
        if target and target:IsA("ScreenGui") then
            container = target
        else
            warn("[UIBuilder] Invalid ScreenGui target, falling back to StarterGui")
            container = Instance.new("ScreenGui")
            container.Name = "UIBuilder_Fallback"
            container.ResetOnSpawn = false
            container.Parent = game:GetService("StarterGui")
        end

    elseif destination == "BillboardGui" then
        if target and target:IsA("BasePart") then
            container = Instance.new("BillboardGui")
            container.Name = "UIBuilder_Billboard"
            container.Size = UDim2.new(4, 0, 3, 0)
            container.StudsOffset = Vector3.new(0, 3, 0)
            container.Adornee = target
            container.Parent = target
        else
            warn("[UIBuilder] BillboardGui requires a BasePart target")
            return nil
        end

    elseif destination == "SurfaceGui" then
        if target and target:IsA("BasePart") then
            container = Instance.new("SurfaceGui")
            container.Name = "UIBuilder_Surface"
            container.Face = Enum.NormalId.Front
            container.Parent = target
        else
            warn("[UIBuilder] SurfaceGui requires a BasePart target")
            return nil
        end

    else
        warn("[UIBuilder] Unknown destination: " .. tostring(destination))
        return nil
    end

    -- Build and parent all children from the root node
    for _, childNode in ipairs(rootNode.Children) do
        local instance = self:_buildNode(childNode)
        if instance then
            instance.Parent = container
        end
    end

    return container
end

return UIFactory
```

- [ ] **Step 2: Manual test in Studio**

```lua
local ThemeEngine = require(path.to.ThemeEngine)
local UIFactory = require(path.to.UIFactory)
local TreeModel = require(path.to.TreeModel)

local engine = ThemeEngine.new()
local factory = UIFactory.new(engine)
local tree = TreeModel.new()

tree:addChild(tree.root, "Frame", "TestFrame", {
    Size = UDim2.new(0, 300, 0, 200),
    BackgroundColor3 = Color3.fromRGB(50, 50, 50),
})

local result = factory:placeInGame(tree.root, "StarterGui")
print(result.Name) -- expect: "UIBuilder_TestFrame"
print(result.Parent) -- expect: StarterGui
print(#result:GetChildren()) -- expect: 1
```

- [ ] **Step 3: Commit**

```bash
git add RobloxUIBuilder/Modules/UIFactory.lua
git commit -m "feat: add UI factory for final placement in StarterGui, ScreenGui, BillboardGui, SurfaceGui"
```

---

### Task 9: Widget UI — Tab Shell and Templates Tab

**Files:**
- Create: `RobloxUIBuilder/Modules/WidgetUI.lua`
- Modify: `RobloxUIBuilder/Plugin.lua`

This is the largest task — builds the actual plugin widget UI. We start with the Templates tab.

- [ ] **Step 1: Create WidgetUI module with Templates tab**

Create `RobloxUIBuilder/Modules/WidgetUI.lua`:

```lua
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

    -- Builder tab state
    self._treeListFrame = nil
    self._propertyFrame = nil
    self._selectedNodeLabel = nil

    self:_buildShell()
    self:_buildTemplatesTab()
    self:_buildBuilderTab()
    self:_buildThemeTab()
    self:_buildPreviewTab()
    self:_switchTab("Templates")

    -- Listen for tree changes to refresh UI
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

-- =====================
-- SHELL (tabs + layout)
-- =====================

function WidgetUI:_buildShell()
    local root = Instance.new("Frame")
    root.Name = "Root"
    root.Size = UDim2.new(1, 0, 1, 0)
    root.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    root.BorderSizePixel = 0
    root.Parent = self.widget
    self._root = root

    -- Tab bar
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

-- =============
-- TEMPLATES TAB
-- =============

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
        -- Category header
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

        -- Template card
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

-- ===========
-- BUILDER TAB
-- ===========

function WidgetUI:_buildBuilderTab()
    local container = self.tabFrames["Builder"]

    -- Left: Component Palette (25% width)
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

            -- Tooltip on hover (using a simple approach)
            local tooltip = ComponentBuilder.getTooltip(compName)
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

    -- Center: Tree View (40% width)
    local treePanel = Instance.new("Frame")
    treePanel.Name = "TreePanel"
    treePanel.Size = UDim2.new(0.4, -4, 1, -32)
    treePanel.Position = UDim2.new(0.25, 2, 0, 0)
    treePanel.BackgroundColor3 = Color3.fromRGB(32, 32, 32)
    treePanel.BorderSizePixel = 0
    treePanel.Parent = container

    -- Tree action buttons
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
            if parent then
                self.treeModel:moveNode(parent, self.treeModel.selectedNode, -1)
            end
        end},
        {Text = "Dn", Order = 2, Callback = function()
            local parent = self.treeModel:findParent(self.treeModel.selectedNode)
            if parent then
                self.treeModel:moveNode(parent, self.treeModel.selectedNode, 1)
            end
        end},
        {Text = "Del", Order = 3, Callback = function()
            local node = self.treeModel.selectedNode
            if node == self.treeModel.root then return end
            local parent = self.treeModel:findParent(node)
            if parent then
                self.treeModel:removeNode(parent, node)
            end
        end},
        {Text = "Dup", Order = 4, Callback = function()
            local node = self.treeModel.selectedNode
            if node == self.treeModel.root then return end
            local parent = self.treeModel:findParent(node)
            if parent then
                self.treeModel:duplicateNode(parent, node)
            end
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

    -- Tree list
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

    -- Right: Property Editor (35% width)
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

    -- Bottom bar: Clear button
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

    -- Initial render
    self:_refreshTreeView()
end

function WidgetUI:_refreshTreeView()
    if not self._treeListFrame then return end

    -- Clear existing rows
    for _, child in ipairs(self._treeListFrame:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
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

    -- Clear existing
    for _, child in ipairs(self._propertyFrame:GetChildren()) do
        if not child:IsA("UIListLayout") then
            child:Destroy()
        end
    end

    local node = self.treeModel.selectedNode
    if not node then return end

    local order = 0

    -- Node name header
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

    -- Name editor
    order = order + 1
    local nameRow = self:_createPropertyRow("Name", node.Name, order, function(val)
        node.Name = val
        self:_refreshTreeView()
    end)
    nameRow.Parent = self._propertyFrame

    -- Properties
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

    -- Help tooltip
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
        if onChanged then
            onChanged(input.Text)
        end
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
        -- Accept "R, G, B" format (0-255)
        local r, g, b = text:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
        if r and g and b then
            return Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b))
        end
    elseif t == "UDim2" then
        -- Accept "sx, ox, sy, oy" format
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

    return nil -- Invalid input, don't apply
end

-- =========
-- THEME TAB
-- =========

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

    -- Preset header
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

    -- Preset buttons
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
            -- Refresh all preset button colors
            for _, child in ipairs(scroll:GetChildren()) do
                if child:IsA("TextButton") and child.LayoutOrder > 1 and child.LayoutOrder <= 1 + #presetNames then
                    local thisName = child.Text:match("%S+")
                    child.BackgroundColor3 = (child.Text:find(presetName))
                        and Color3.fromRGB(0, 100, 180) or Color3.fromRGB(45, 45, 45)
                end
            end
        end)
    end

    -- Override section header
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

    -- Override property rows for color properties
    local colorProps = {"PrimaryColor", "SecondaryColor", "AccentColor", "BackgroundColor", "TextColor", "StrokeColor"}
    for i, prop in ipairs(colorProps) do
        overrideOrder = overrideOrder + 1
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 28)
        row.BackgroundTransparency = 1
        row.LayoutOrder = overrideOrder
        row.Parent = scroll

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(0.45, 0, 1, 0)
        label.Text = "  " .. prop
        label.Font = Enum.Font.Gotham
        label.TextSize = 11
        label.TextColor3 = Color3.fromRGB(160, 160, 160)
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.BackgroundTransparency = 1
        label.Parent = row

        local input = Instance.new("TextBox")
        input.Size = UDim2.new(0.4, 0, 0, 22)
        input.Position = UDim2.new(0.45, 0, 0, 3)
        input.PlaceholderText = "R, G, B"
        input.Font = Enum.Font.Code
        input.TextSize = 11
        input.TextColor3 = Color3.fromRGB(220, 220, 220)
        input.BackgroundColor3 = Color3.fromRGB(42, 42, 42)
        input.BorderSizePixel = 0
        input.ClearTextOnFocus = false
        input.Parent = row

        local inputCorner = Instance.new("UICorner")
        inputCorner.CornerRadius = UDim.new(0, 4)
        inputCorner.Parent = input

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

        input.FocusLost:Connect(function()
            local r, g, b = input.Text:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
            if r and g and b then
                self.themeEngine:setOverride(prop, Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b)))
                input.TextColor3 = Color3.fromRGB(220, 220, 220)
            else
                input.TextColor3 = Color3.fromRGB(255, 80, 80)
            end
        end)

        resetBtn.MouseButton1Click:Connect(function()
            self.themeEngine:clearOverride(prop)
            input.Text = ""
            input.TextColor3 = Color3.fromRGB(220, 220, 220)
        end)
    end
end

-- ===========
-- PREVIEW TAB
-- ===========

function WidgetUI:_buildPreviewTab()
    local container = self.tabFrames["Preview"]

    -- Preview area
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

    -- Bottom controls
    local controlBar = Instance.new("Frame")
    controlBar.Name = "Controls"
    controlBar.Size = UDim2.new(1, -10, 0, 78)
    controlBar.Position = UDim2.new(0, 5, 1, -83)
    controlBar.BackgroundTransparency = 1
    controlBar.Parent = container

    -- Destination dropdown label
    local destLabel = Instance.new("TextLabel")
    destLabel.Size = UDim2.new(0, 80, 0, 24)
    destLabel.Text = "Place in:"
    destLabel.Font = Enum.Font.GothamBold
    destLabel.TextSize = 12
    destLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
    destLabel.TextXAlignment = Enum.TextXAlignment.Left
    destLabel.BackgroundTransparency = 1
    destLabel.Parent = controlBar

    -- Destination buttons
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

    -- Place button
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
            -- Use currently selected part in Studio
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

    -- Script Templates button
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

    -- Script panel (initially hidden)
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

    -- Populate script templates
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

        local descLabel = Instance.new("TextLabel")
        descLabel.Size = UDim2.new(1, -16, 0, 16)
        descLabel.Position = UDim2.new(0, 8, 0, 38)
        descLabel.Text = scriptTemplate.Description
        descLabel.Font = Enum.Font.Gotham
        descLabel.TextSize = 10
        descLabel.TextColor3 = Color3.fromRGB(130, 130, 130)
        descLabel.TextXAlignment = Enum.TextXAlignment.Left
        descLabel.BackgroundTransparency = 1
        descLabel.Parent = card

        -- "Copy" button — creates a Script in ServerScriptService with the content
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
            -- Create a ModuleScript with the template content so user can copy it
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
```

- [ ] **Step 2: Update Plugin.lua to use WidgetUI**

Replace `RobloxUIBuilder/Plugin.lua` with:

```lua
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

-- Initialize the full UI
local WidgetUI = require(script.Parent.Modules.WidgetUI)
local ui = WidgetUI.new(widget)

-- Toggle widget visibility
toggleButton.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)
```

- [ ] **Step 3: Manual test in Studio**

1. Install the plugin folder in your Roblox Studio plugins directory.
2. Click the "UI Builder" toolbar button.
3. **Templates tab:** Verify template cards appear. Click "Main Menu" — verify it loads into Builder tab.
4. **Builder tab:** Verify tree view shows the loaded template hierarchy. Click nodes to select. Use palette to add components. Test Up/Dn/Del/Dup/Undo buttons.
5. **Theme tab:** Click different presets. Enter custom color overrides in "R, G, B" format. Click reset buttons.
6. **Preview tab:** Verify live preview renders. Click destination buttons. Click "Place in Game" — verify UI appears in StarterGui. Click "Script Templates" — verify panel toggles with template cards.

- [ ] **Step 4: Commit**

```bash
git add RobloxUIBuilder/Modules/WidgetUI.lua RobloxUIBuilder/Plugin.lua
git commit -m "feat: add complete widget UI with all four tabs (templates, builder, theme, preview)"
```

---

### Task 10: Export/Import (Power User Feature)

**Files:**
- Modify: `RobloxUIBuilder/Modules/WidgetUI.lua`

Adds export/import buttons to the Builder tab bottom bar.

- [ ] **Step 1: Add export/import to the Builder tab bottom bar**

In `RobloxUIBuilder/Modules/WidgetUI.lua`, find the `_buildBuilderTab` function's bottom bar section (after the `clearBtn` creation). Add the following after the `clearBtn.MouseButton1Click` connection:

```lua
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
        -- Create a StringValue in ServerStorage with the exported data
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
```

- [ ] **Step 2: Manual test in Studio**

1. Build a UI in the Builder tab.
2. Click "Export" — verify a StringValue appears in ServerStorage with JSON data.
3. Clear the builder. Select the exported StringValue in the Explorer.
4. Click "Import" — verify the UI tree reloads from the JSON.

- [ ] **Step 3: Commit**

```bash
git add RobloxUIBuilder/Modules/WidgetUI.lua
git commit -m "feat: add export/import functionality for sharing UI trees as JSON"
```

---

### Task 11: Final Integration Test

**Files:** None (testing only)

- [ ] **Step 1: Full end-to-end test**

Install the complete plugin and run through this checklist:

1. Open Roblox Studio, click "UI Builder" in toolbar — widget opens
2. **Templates:** Click each template — verify it loads into Builder
3. **Builder:** Add components from palette, verify they appear in tree. Select nodes, edit properties. Use Up/Dn/Del/Dup/Undo. Verify property "?" help buttons exist.
4. **Theme:** Switch between all 8 presets. Override a color, verify preview updates. Reset override.
5. **Preview:** Verify live preview matches builder state. Place UI into StarterGui — verify real instances created. Place into BillboardGui (select a Part first). Place into SurfaceGui.
6. **Script Templates:** Click "Script Templates" button, verify panel shows. Click "Copy" on a template — verify ModuleScript created in ServerStorage with correct content.
7. **Export/Import:** Export a tree, clear, import — verify round-trip.
8. **Edge cases:** Create 50+ components, verify no lag. Rapidly switch themes. Undo multiple times. Delete the root's only child and undo.

- [ ] **Step 2: Commit final state**

```bash
git add -A
git commit -m "chore: complete end-to-end integration testing"
```
