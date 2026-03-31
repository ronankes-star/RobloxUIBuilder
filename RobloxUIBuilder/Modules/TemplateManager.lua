-- TemplateManager.lua
-- Pre-built UI template definitions

local TemplateManager = {}

local TEMPLATES = {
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
