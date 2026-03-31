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
