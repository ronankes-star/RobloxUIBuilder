-- ComponentBuilder.lua
-- Component palette definitions, defaults, tooltips, and property metadata

local ComponentBuilder = {}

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

function ComponentBuilder.getTooltip(componentType)
    return ComponentBuilder.TOOLTIPS[componentType] or "No description available"
end

function ComponentBuilder.getPropertyHelp(propertyName)
    return ComponentBuilder.PROPERTY_HELP[propertyName] or "No description available"
end

return ComponentBuilder
