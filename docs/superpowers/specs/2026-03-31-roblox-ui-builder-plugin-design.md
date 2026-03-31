# Roblox UI Builder Plugin — Design Spec

## Overview

A Roblox Studio plugin that enables users to create any type of GUI through a hybrid system: start from pre-built templates or build from individual components. Features preset themes with full customization, live preview before committing to the game, and script templates provided as copyable text. Designed for all skill levels — approachable for beginners, powerful for experienced developers.

## Plugin Structure

Single `DockWidgetPluginGui` with four tabs:

1. **Templates Tab** — Grid of categorized pre-built UI templates
2. **Builder Tab** — Component palette + tree view + property editor
3. **Theme Tab** — Preset theme selector + full property override panel
4. **Preview Tab** — Live preview + placement controls + script template access

## File Layout

```
RobloxUIBuilder/
  Plugin.lua                -- Entry point, toolbar button, widget creation
  Modules/
    TemplateManager.lua     -- Template definitions and loading
    ComponentBuilder.lua    -- Component palette and hierarchy management
    ThemeEngine.lua         -- Theme presets and custom styling
    PreviewRenderer.lua     -- Live preview generation
    ScriptTemplates.lua     -- Script template library
    UIFactory.lua           -- Creates real Roblox GUI instances from builder state
    WidgetUI.lua            -- All plugin widget UI (tabs, panels, controls)
```

## Tab Details

### Templates Tab

A scrollable grid of template cards, organized by category:

| Category | Templates |
|----------|-----------|
| Menus | Main menu, pause menu, settings menu |
| HUD | Health bar, minimap, score display, hotbar |
| Shops | Item shop, currency shop, upgrade shop |
| Inventory | Grid inventory, list inventory |
| Social | Chat frame, leaderboard, player list |
| Dialogs | Confirmation dialog, notification toast, info popup |

Each card shows a thumbnail preview and name. Clicking a template loads its predefined tree into the Builder tab where the user can fully customize it.

### Builder Tab

**Left panel — Component Palette:**

| Category | Components |
|----------|-----------|
| Layout | Frame, ScrollingFrame, CanvasGroup |
| Text | TextLabel, TextButton, TextBox |
| Images | ImageLabel, ImageButton |
| Constraints | UIListLayout, UIGridLayout, UIPadding, UIAspectRatioConstraint |
| Effects | UICorner, UIStroke, UIGradient |

Components are added by clicking them in the palette, which appends them as a child of the currently selected node in the tree.

**Center — Tree View:**

An indented hierarchy list (similar to Roblox's Explorer panel). Users click to select a node, which opens its properties in the right panel. Nodes can be:
- Reordered via up/down buttons
- Nested/unnested via indent/outdent buttons
- Deleted via a remove button
- Duplicated (with children) via a duplicate button

**Right panel — Property Editor:**

Displays all editable properties for the selected component. Properties are grouped logically:
- **Transform:** Size (UDim2), Position (UDim2), AnchorPoint (Vector2)
- **Appearance:** BackgroundColor3, BackgroundTransparency, BorderSizePixel
- **Text (if applicable):** Text, TextColor3, TextSize, Font
- **Image (if applicable):** Image (asset ID), ImageColor3, ScaleType

Each property has a "?" tooltip icon with a one-line explanation. Invalid inputs show inline red error text and are not applied.

### Theme Tab

**Preset Themes:**
- Dark, Light, Sci-Fi, Fantasy, Minimal, Neon, Pastel, Retro

Each theme defines values for:
- Primary, Secondary, Accent colors
- Background color
- Text color
- Font family
- Default corner radius
- Default transparency
- Stroke color and thickness

**Custom Override Panel:**

Below the preset selector, every theme property can be individually overridden. Overridden properties show a "reset" button to revert to the theme default. Changes apply live to the preview.

**Bulk operations:**
- Apply a color to all buttons at once
- Apply a font to all text elements at once

### Preview Tab

**Live Preview:**

A rendered representation of the current UI tree with the active theme applied. Updates automatically as the user edits in the Builder or Theme tabs.

**Placement Controls:**

A "Place in Game" button with a dropdown to choose destination:
- StarterGui (default) — creates a ScreenGui with the UI inside
- Existing ScreenGui — user selects from a list of ScreenGuis in the Explorer
- BillboardGui — attaches to a selected Part
- SurfaceGui — attaches to a selected Part face

**Script Templates:**

A "Copy Script Templates" button that opens a panel showing relevant script snippets for the current UI. Each snippet has a copy button. Scripts are never auto-inserted — always provided as copyable text.

Script categories per template type:
- **Shop:** Purchase handler, currency check, item display population
- **Inventory:** Item grid population, item selection, drag-and-drop stub
- **Menu:** Button navigation, settings save/load, scene transition
- **HUD:** Value binding (health, score), animation tweens
- **Dialog:** Open/close toggle, confirmation callback

## Internal Data Model

The plugin maintains an in-memory tree structure. Each node contains:

```lua
{
    Type = "TextButton",          -- Roblox class name
    Name = "BuyButton",           -- Instance name
    Properties = {                -- Roblox property values
        Size = UDim2.new(0, 200, 0, 50),
        Text = "Buy",
        BackgroundColor3 = Color3.fromRGB(50, 50, 50),
    },
    ThemeOverrides = {            -- Properties that override the theme
        BackgroundColor3 = Color3.fromRGB(0, 170, 255),
    },
    Children = { ... },           -- Nested nodes
}
```

## Data Flow

```
User action (add/edit/move/delete component)
  -> Updates internal tree model
  -> ThemeEngine merges theme defaults with per-node overrides
  -> PreviewRenderer generates a live preview from the themed tree
  -> On "Place in game": UIFactory walks the tree and creates real Roblox instances
```

**Template loading:**
```
User picks a template
  -> TemplateManager returns a predefined tree structure
  -> Tree is loaded into the Builder tab
  -> User can modify, rearrange, delete, or add any node
  -> Theme is applied on top
```

## Error Handling

- **Invalid property values:** Property editor validates before applying. Red inline text on invalid input, value not applied.
- **Placement failures:** If target parent doesn't exist, show a notice and fall back to creating a new ScreenGui in StarterGui.
- **Template validation:** Templates are hardcoded data tables validated at plugin load. Malformed templates are skipped silently.
- **Widget lifecycle:** Internal tree model persists in memory for the Studio session. Closing and reopening the widget resumes from the same state.

## UX: Beginner-Friendly Features

- Tooltips on every component in the palette explaining what it does
- "?" icon on each property with a one-line description
- Sensible default values for all properties (no blank/zero sizes)
- Undo button that reverts the last tree change (single-level undo stack)

## UX: Power-User Features

- Duplicate node with all children
- Copy/paste subtrees within the tree
- Bulk theme override (apply a color to all buttons, a font to all text)
- Export/import tree as a serialized string for sharing or reuse across projects

## Testing Strategy

- **Manual testing in Studio:** Primary method. Install plugin, exercise each tab, create UIs from templates and from scratch, apply themes, preview, and place.
- **Template validation:** Each template's data table validated at plugin load for required fields.
- **Edge cases:** Deeply nested hierarchies (10+ levels), rapid theme switching, placement into BillboardGui/SurfaceGui, large component counts (50+ elements).
