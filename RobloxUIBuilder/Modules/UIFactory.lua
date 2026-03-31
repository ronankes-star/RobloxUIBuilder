-- UIFactory.lua
-- Creates final Roblox GUI instances for placement in the game

local UIFactory = {}
UIFactory.__index = UIFactory

function UIFactory.new(themeEngine)
    local self = setmetatable({}, UIFactory)
    self.themeEngine = themeEngine
    return self
end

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

    for _, childNode in ipairs(rootNode.Children) do
        local instance = self:_buildNode(childNode)
        if instance then
            instance.Parent = container
        end
    end

    return container
end

return UIFactory
