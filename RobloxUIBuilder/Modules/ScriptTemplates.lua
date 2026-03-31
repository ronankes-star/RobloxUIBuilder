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
