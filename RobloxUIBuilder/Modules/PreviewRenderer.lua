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

function PreviewRenderer:renderPreview(rootNode)
    if not self._previewContainer then
        warn("[UIBuilder] No preview container set")
        return nil
    end

    for _, child in ipairs(self._previewContainer:GetChildren()) do
        if not child:IsA("UIListLayout") and not child:IsA("UIGridLayout") then
            child:Destroy()
        end
    end

    for _, childNode in ipairs(rootNode.Children) do
        self:_renderNode(childNode, self._previewContainer)
    end

    return self._previewContainer
end

function PreviewRenderer:clearPreview()
    if not self._previewContainer then
        return
    end
    for _, child in ipairs(self._previewContainer:GetChildren()) do
        child:Destroy()
    end
end

return PreviewRenderer
