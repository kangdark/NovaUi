--[[
    ╔═══════════════════════════════════════════════════════════════╗
    ║                    NOVA UI LIBRARY v2.0                      ║
    ║          Modern Roblox UI Framework by Nova Team             ║
    ║                                                               ║
    ║  Features:                                                    ║
    ║  • Multi-window with drag & resize                           ║
    ║  • Tabs, Sections, Buttons, Toggles, Sliders                 ║
    ║  • Dropdowns (searchable), Color Pickers, Keybinds           ║
    ║  • Notification system, Tooltips, Rich text                  ║
    ║  • Theme engine (dark/light/custom)                          ║
    ║  • Config save/load, Smooth animations                       ║
    ║  • Delta Executor compatible, zero external deps             ║
    ╚═══════════════════════════════════════════════════════════════╝
--]]

local Nova = {}
Nova.__index = Nova
Nova.Version = "2.0.0"
Nova.Windows = {}
Nova.Notifications = {}
Nova.ActiveKeybinds = {}
Nova.Config = {}
Nova.Connections = {}
Nova._nextId = 0

-- ─────────────────────────────────────────────
--  SERVICES
-- ─────────────────────────────────────────────
local Players           = game:GetService("Players")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")
local TextService       = game:GetService("TextService")
local HttpService       = game:GetService("HttpService")
local CoreGui           = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Mouse       = LocalPlayer:GetMouse()

-- ─────────────────────────────────────────────
--  UTILITY HELPERS
-- ─────────────────────────────────────────────
local Util = {}

--- Generates a unique incremental ID
function Util.UID()
    Nova._nextId = Nova._nextId + 1
    return "nova_" .. Nova._nextId
end

--- Safe pcall wrapper with fallback
function Util.Safe(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        warn("[Nova UI] Error: " .. tostring(err))
    end
    return ok, err
end

--- Tween shorthand
--- @param obj Instance
--- @param props table
--- @param duration number
--- @param style Enum.EasingStyle
--- @param dir Enum.EasingDirection
function Util.Tween(obj, props, duration, style, dir)
    duration = duration or 0.2
    style    = style    or Enum.EasingStyle.Quart
    dir      = dir      or Enum.EasingDirection.Out
    local info = TweenInfo.new(duration, style, dir)
    local tw   = TweenService:Create(obj, info, props)
    tw:Play()
    return tw
end

--- Color lerp between two Color3 values
function Util.LerpColor(a, b, t)
    return Color3.new(
        a.R + (b.R - a.R) * t,
        a.G + (b.G - a.G) * t,
        a.B + (b.B - a.B) * t
    )
end

--- Convert hex string to Color3  e.g. "#FF5733" or "FF5733"
function Util.HexToColor(hex)
    hex = hex:gsub("#","")
    return Color3.fromRGB(
        tonumber(hex:sub(1,2), 16),
        tonumber(hex:sub(3,4), 16),
        tonumber(hex:sub(5,6), 16)
    )
end

--- Convert Color3 to hex string
function Util.ColorToHex(c)
    return string.format("#%02X%02X%02X",
        math.clamp(math.round(c.R*255), 0, 255),
        math.clamp(math.round(c.G*255), 0, 255),
        math.clamp(math.round(c.B*255), 0, 255)
    )
end

--- Deep-copy a table
function Util.DeepCopy(t)
    if type(t) ~= "table" then return t end
    local copy = {}
    for k, v in pairs(t) do
        copy[k] = Util.DeepCopy(v)
    end
    return copy
end

--- Clamp a number between min and max
function Util.Clamp(n, min, max)
    return math.max(min, math.min(max, n))
end

--- Create a UDim2 from absolute pixels
function Util.Abs(x, y, w, h)
    return UDim2.fromOffset(x, y), Vector2.new(w, h)
end

--- Ripple effect on click
function Util.Ripple(parent, x, y)
    local rip = Instance.new("Frame")
    rip.BackgroundColor3 = Color3.new(1,1,1)
    rip.BackgroundTransparency = 0.7
    rip.Size = UDim2.fromOffset(0, 0)
    rip.Position = UDim2.fromOffset(x, y)
    rip.AnchorPoint = Vector2.new(0.5, 0.5)
    rip.ZIndex = 20
    rip.ClipsDescendants = false
    local corner = Instance.new("UICorner", rip)
    corner.CornerRadius = UDim.new(1, 0)
    rip.Parent = parent

    local size = math.max(parent.AbsoluteSize.X, parent.AbsoluteSize.Y) * 2
    Util.Tween(rip, {
        Size = UDim2.fromOffset(size, size),
        BackgroundTransparency = 1
    }, 0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

    game:GetService("Debris"):AddItem(rip, 0.55)
end

-- ─────────────────────────────────────────────
--  THEME ENGINE
-- ─────────────────────────────────────────────
Nova.Themes = {
    Dark = {
        -- Window
        WindowBG        = Util.HexToColor("#111318"),
        WindowBorder    = Util.HexToColor("#1E2028"),
        TitleBar        = Util.HexToColor("#0D0F14"),
        TitleText       = Util.HexToColor("#EAEAEA"),
        SubText         = Util.HexToColor("#7A7F8E"),

        -- Tab bar
        TabBar          = Util.HexToColor("#0D0F14"),
        TabActive       = Util.HexToColor("#5B72FF"),
        TabInactive     = Util.HexToColor("#1A1D26"),
        TabText         = Util.HexToColor("#EAEAEA"),
        TabTextInactive = Util.HexToColor("#555B6E"),

        -- Section
        SectionBG       = Util.HexToColor("#161921"),
        SectionBorder   = Util.HexToColor("#1E2028"),
        SectionText     = Util.HexToColor("#5B72FF"),

        -- Accent / brand
        Accent          = Util.HexToColor("#5B72FF"),
        AccentHover     = Util.HexToColor("#7286FF"),
        AccentDark      = Util.HexToColor("#3A4FCC"),

        -- Components
        ButtonBG        = Util.HexToColor("#1E2231"),
        ButtonText      = Util.HexToColor("#EAEAEA"),
        ToggleOff       = Util.HexToColor("#252835"),
        ToggleOn        = Util.HexToColor("#5B72FF"),
        ToggleKnob      = Util.HexToColor("#FFFFFF"),
        SliderBG        = Util.HexToColor("#1A1D26"),
        SliderFill      = Util.HexToColor("#5B72FF"),
        SliderKnob      = Util.HexToColor("#FFFFFF"),
        InputBG         = Util.HexToColor("#1A1D26"),
        InputBorder     = Util.HexToColor("#2A2E3D"),
        InputText       = Util.HexToColor("#EAEAEA"),
        InputPlaceholder= Util.HexToColor("#555B6E"),
        DropdownBG      = Util.HexToColor("#1A1D26"),
        DropdownItem    = Util.HexToColor("#1E2231"),
        DropdownHover   = Util.HexToColor("#252835"),

        -- Notification
        NotifBG         = Util.HexToColor("#161921"),
        NotifBorder     = Util.HexToColor("#5B72FF"),
        NotifSuccess    = Util.HexToColor("#2ECC71"),
        NotifWarning    = Util.HexToColor("#F39C12"),
        NotifError      = Util.HexToColor("#E74C3C"),
        NotifInfo       = Util.HexToColor("#5B72FF"),
        NotifText       = Util.HexToColor("#EAEAEA"),

        -- Scrollbar
        ScrollBar       = Util.HexToColor("#2A2E3D"),

        -- Tooltip
        TooltipBG       = Util.HexToColor("#0D0F14"),
        TooltipText     = Util.HexToColor("#EAEAEA"),

        -- Misc
        Separator       = Util.HexToColor("#1E2028"),
        Shadow          = Util.HexToColor("#000000"),
        Overlay         = Util.HexToColor("#000000"),
    },

    Light = {
        WindowBG        = Util.HexToColor("#F4F5F7"),
        WindowBorder    = Util.HexToColor("#D8DBE2"),
        TitleBar        = Util.HexToColor("#FFFFFF"),
        TitleText       = Util.HexToColor("#1A1A2E"),
        SubText         = Util.HexToColor("#6B7280"),
        TabBar          = Util.HexToColor("#FFFFFF"),
        TabActive       = Util.HexToColor("#4F63E7"),
        TabInactive     = Util.HexToColor("#F4F5F7"),
        TabText         = Util.HexToColor("#1A1A2E"),
        TabTextInactive = Util.HexToColor("#9CA3AF"),
        SectionBG       = Util.HexToColor("#FFFFFF"),
        SectionBorder   = Util.HexToColor("#E5E7EB"),
        SectionText     = Util.HexToColor("#4F63E7"),
        Accent          = Util.HexToColor("#4F63E7"),
        AccentHover     = Util.HexToColor("#6477F0"),
        AccentDark      = Util.HexToColor("#3A4FCC"),
        ButtonBG        = Util.HexToColor("#EEF0FF"),
        ButtonText      = Util.HexToColor("#1A1A2E"),
        ToggleOff       = Util.HexToColor("#D1D5DB"),
        ToggleOn        = Util.HexToColor("#4F63E7"),
        ToggleKnob      = Util.HexToColor("#FFFFFF"),
        SliderBG        = Util.HexToColor("#E5E7EB"),
        SliderFill      = Util.HexToColor("#4F63E7"),
        SliderKnob      = Util.HexToColor("#FFFFFF"),
        InputBG         = Util.HexToColor("#FFFFFF"),
        InputBorder     = Util.HexToColor("#D1D5DB"),
        InputText       = Util.HexToColor("#1A1A2E"),
        InputPlaceholder= Util.HexToColor("#9CA3AF"),
        DropdownBG      = Util.HexToColor("#FFFFFF"),
        DropdownItem    = Util.HexToColor("#F9FAFB"),
        DropdownHover   = Util.HexToColor("#EEF0FF"),
        NotifBG         = Util.HexToColor("#FFFFFF"),
        NotifBorder     = Util.HexToColor("#4F63E7"),
        NotifSuccess    = Util.HexToColor("#10B981"),
        NotifWarning    = Util.HexToColor("#F59E0B"),
        NotifError      = Util.HexToColor("#EF4444"),
        NotifInfo       = Util.HexToColor("#4F63E7"),
        NotifText       = Util.HexToColor("#1A1A2E"),
        ScrollBar       = Util.HexToColor("#D1D5DB"),
        TooltipBG       = Util.HexToColor("#1A1A2E"),
        TooltipText     = Util.HexToColor("#FFFFFF"),
        Separator       = Util.HexToColor("#E5E7EB"),
        Shadow          = Util.HexToColor("#000000"),
        Overlay         = Util.HexToColor("#000000"),
    },

    Neon = {
        WindowBG        = Util.HexToColor("#08080F"),
        WindowBorder    = Util.HexToColor("#0F1120"),
        TitleBar        = Util.HexToColor("#05050A"),
        TitleText       = Util.HexToColor("#E0E0FF"),
        SubText         = Util.HexToColor("#6060A0"),
        TabBar          = Util.HexToColor("#05050A"),
        TabActive       = Util.HexToColor("#00FFCC"),
        TabInactive     = Util.HexToColor("#0F1020"),
        TabText         = Util.HexToColor("#E0E0FF"),
        TabTextInactive = Util.HexToColor("#404070"),
        SectionBG       = Util.HexToColor("#0C0C1A"),
        SectionBorder   = Util.HexToColor("#0F1120"),
        SectionText     = Util.HexToColor("#00FFCC"),
        Accent          = Util.HexToColor("#00FFCC"),
        AccentHover     = Util.HexToColor("#33FFD6"),
        AccentDark      = Util.HexToColor("#00BF99"),
        ButtonBG        = Util.HexToColor("#0F1A20"),
        ButtonText      = Util.HexToColor("#00FFCC"),
        ToggleOff       = Util.HexToColor("#0F1020"),
        ToggleOn        = Util.HexToColor("#00FFCC"),
        ToggleKnob      = Util.HexToColor("#FFFFFF"),
        SliderBG        = Util.HexToColor("#0F1020"),
        SliderFill      = Util.HexToColor("#00FFCC"),
        SliderKnob      = Util.HexToColor("#FFFFFF"),
        InputBG         = Util.HexToColor("#0F1020"),
        InputBorder     = Util.HexToColor("#00FFCC"),
        InputText       = Util.HexToColor("#E0E0FF"),
        InputPlaceholder= Util.HexToColor("#404070"),
        DropdownBG      = Util.HexToColor("#0F1020"),
        DropdownItem    = Util.HexToColor("#0C0C1A"),
        DropdownHover   = Util.HexToColor("#0F1A20"),
        NotifBG         = Util.HexToColor("#0C0C1A"),
        NotifBorder     = Util.HexToColor("#00FFCC"),
        NotifSuccess    = Util.HexToColor("#00FFCC"),
        NotifWarning    = Util.HexToColor("#FFCC00"),
        NotifError      = Util.HexToColor("#FF3366"),
        NotifInfo       = Util.HexToColor("#00FFCC"),
        NotifText       = Util.HexToColor("#E0E0FF"),
        ScrollBar       = Util.HexToColor("#0F1A20"),
        TooltipBG       = Util.HexToColor("#05050A"),
        TooltipText     = Util.HexToColor("#00FFCC"),
        Separator       = Util.HexToColor("#0F1120"),
        Shadow          = Util.HexToColor("#000000"),
        Overlay         = Util.HexToColor("#000000"),
    },
}

-- Active theme (defaults to Dark)
Nova.ActiveTheme = Util.DeepCopy(Nova.Themes.Dark)

--- Apply a named or custom theme
--- @param nameOrTable string|table  Theme name ("Dark","Light","Neon") or custom table
function Nova:SetTheme(nameOrTable)
    if type(nameOrTable) == "string" then
        local t = self.Themes[nameOrTable]
        assert(t, "[Nova] Unknown theme: " .. nameOrTable)
        self.ActiveTheme = Util.DeepCopy(t)
    elseif type(nameOrTable) == "table" then
        -- Merge custom on top of Dark base
        local base = Util.DeepCopy(self.Themes.Dark)
        for k, v in pairs(nameOrTable) do
            base[k] = v
        end
        self.ActiveTheme = base
    end
end

local T = setmetatable({}, {
    __index = function(_, k) return Nova.ActiveTheme[k] end
})

-- ─────────────────────────────────────────────
--  GUI ROOT SETUP
-- ─────────────────────────────────────────────
local function GetScreenGui()
    -- Try CoreGui first (executor environments), fall back to PlayerGui
    local sgName = "NovaUI_ScreenGui"
    local parent

    local ok = pcall(function()
        parent = CoreGui
    end)
    if not ok then
        parent = LocalPlayer:WaitForChild("PlayerGui")
    end

    local existing = parent:FindFirstChild(sgName)
    if existing then existing:Destroy() end

    local sg = Instance.new("ScreenGui")
    sg.Name            = sgName
    sg.ResetOnSpawn    = false
    sg.ZIndexBehavior  = Enum.ZIndexBehavior.Sibling
    sg.DisplayOrder    = 999
    sg.IgnoreGuiInset  = true
    sg.Parent          = parent
    return sg
end

Nova._ScreenGui = nil
Nova._NotifHolder = nil
Nova._TooltipFrame = nil

--- Initialize (or re-initialize) the root ScreenGui
function Nova:Init()
    if self._ScreenGui and self._ScreenGui.Parent then return end
    self._ScreenGui = GetScreenGui()

    -- Notification holder (right side)
    local nh = Instance.new("Frame")
    nh.Name                  = "NotificationHolder"
    nh.BackgroundTransparency = 1
    nh.Size                  = UDim2.new(0, 320, 1, 0)
    nh.Position              = UDim2.new(1, -330, 0, 0)
    nh.AnchorPoint           = Vector2.new(0, 0)
    nh.ZIndex                = 500
    nh.Parent                = self._ScreenGui
    local nl = Instance.new("UIListLayout", nh)
    nl.VerticalAlignment = Enum.VerticalAlignment.Bottom
    nl.HorizontalAlignment = Enum.HorizontalAlignment.Right
    nl.Padding = UDim.new(0, 8)
    nl.SortOrder = Enum.SortOrder.LayoutOrder
    local np = Instance.new("UIPadding", nh)
    np.PaddingBottom = UDim.new(0, 16)
    np.PaddingRight  = UDim.new(0, 8)
    self._NotifHolder = nh

    -- Global tooltip frame (hidden until hovered)
    local tf = Instance.new("Frame")
    tf.Name                  = "NovaTooltip"
    tf.BackgroundColor3      = T.TooltipBG
    tf.BackgroundTransparency = 1
    tf.Size                  = UDim2.fromOffset(0, 0)
    tf.ZIndex                = 999
    tf.AutomaticSize         = Enum.AutomaticSize.XY
    tf.Visible               = false
    local tc = Instance.new("UICorner", tf)
    tc.CornerRadius = UDim.new(0, 6)
    local tp = Instance.new("UIPadding", tf)
    tp.PaddingLeft   = UDim.new(0, 10)
    tp.PaddingRight  = UDim.new(0, 10)
    tp.PaddingTop    = UDim.new(0, 6)
    tp.PaddingBottom = UDim.new(0, 6)
    local tl = Instance.new("TextLabel", tf)
    tl.Name                  = "Label"
    tl.BackgroundTransparency = 1
    tl.TextColor3            = T.TooltipText
    tl.Font                  = Enum.Font.GothamMedium
    tl.TextSize              = 13
    tl.Text                  = ""
    tl.AutomaticSize         = Enum.AutomaticSize.XY
    tl.RichText              = true
    tf.Parent = self._ScreenGui
    self._TooltipFrame = tf

    -- Update tooltip position every frame
    table.insert(self.Connections, RunService.RenderStepped:Connect(function()
        if tf.Visible then
            local mx, my = Mouse.X, Mouse.Y
            tf.Position = UDim2.fromOffset(mx + 14, my + 14)
        end
    end))
end

--- Attach a tooltip to a GuiObject
--- @param obj GuiObject
--- @param text string  (supports RichText)
function Nova:AttachTooltip(obj, text)
    local tf = self._TooltipFrame
    obj.MouseEnter:Connect(function()
        tf:FindFirstChild("Label").Text = text
        tf.BackgroundColor3 = T.TooltipBG
        tf:FindFirstChild("Label").TextColor3 = T.TooltipText
        tf.Visible = true
        Util.Tween(tf, {BackgroundTransparency = 0.1}, 0.15)
    end)
    obj.MouseLeave:Connect(function()
        tf.Visible = false
    end)
end

-- ─────────────────────────────────────────────
--  MAKE DRAGGABLE (+ optional resize handle)
-- ─────────────────────────────────────────────
local function MakeDraggable(handle, frame, onDrag)
    local dragging = false
    local startPos, startFramePos

    handle.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging    = true
            startPos    = inp.Position
            startFramePos = frame.Position
        end
    end)

    UserInputService.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = inp.Position - startPos
            frame.Position = UDim2.new(
                startFramePos.X.Scale,
                startFramePos.X.Offset + delta.X,
                startFramePos.Y.Scale,
                startFramePos.Y.Offset + delta.Y
            )
            if onDrag then onDrag() end
        end
    end)

    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end

local function MakeResizable(resizeHandle, frame, minW, minH)
    minW = minW or 300
    minH = minH or 200
    local resizing = false
    local startPos, startSize

    resizeHandle.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            resizing  = true
            startPos  = inp.Position
            startSize = frame.AbsoluteSize
        end
    end)

    UserInputService.InputChanged:Connect(function(inp)
        if resizing and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = inp.Position - startPos
            local newW  = math.max(minW, startSize.X + delta.X)
            local newH  = math.max(minH, startSize.Y + delta.Y)
            frame.Size = UDim2.fromOffset(newW, newH)
        end
    end)

    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            resizing = false
        end
    end)

    -- Cursor change on hover
    resizeHandle.MouseEnter:Connect(function()
        Mouse.Icon = "rbxasset://textures/ui/resize.png"
    end)
    resizeHandle.MouseLeave:Connect(function()
        Mouse.Icon = ""
    end)
end

-- ─────────────────────────────────────────────
--  COMPONENT CONSTRUCTORS (internal helpers)
-- ─────────────────────────────────────────────

--- Creates a rounded frame with optional stroke
local function NewFrame(parent, size, pos, color, radius, zindex)
    local f = Instance.new("Frame")
    f.BackgroundColor3 = color or T.WindowBG
    f.Size             = size  or UDim2.fromOffset(100, 100)
    f.Position         = pos   or UDim2.fromOffset(0, 0)
    f.ZIndex           = zindex or 1
    f.ClipsDescendants = false
    local c = Instance.new("UICorner", f)
    c.CornerRadius = UDim.new(0, radius or 10)
    f.Parent = parent
    return f
end

--- Creates a TextLabel
local function NewLabel(parent, text, size, pos, color, font, textSize, zindex, richText)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text       = text    or ""
    l.Size       = size    or UDim2.fromOffset(100, 20)
    l.Position   = pos     or UDim2.fromOffset(0, 0)
    l.TextColor3 = color   or T.TitleText
    l.Font       = font    or Enum.Font.GothamMedium
    l.TextSize   = textSize or 14
    l.ZIndex     = zindex   or 2
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.RichText   = richText or false
    l.Parent     = parent
    return l
end

--- Creates a TextButton
local function NewButton(parent, text, size, pos, color, textColor, font, textSize, zindex)
    local b = Instance.new("TextButton")
    b.BackgroundColor3 = color    or T.ButtonBG
    b.Text             = text     or "Button"
    b.Size             = size     or UDim2.fromOffset(100, 34)
    b.Position         = pos      or UDim2.fromOffset(0, 0)
    b.TextColor3       = textColor or T.ButtonText
    b.Font             = font     or Enum.Font.GothamMedium
    b.TextSize         = textSize or 14
    b.ZIndex           = zindex   or 2
    b.AutoButtonColor  = false
    b.ClipsDescendants = true
    local c = Instance.new("UICorner", b)
    c.CornerRadius = UDim.new(0, 8)
    b.Parent = parent
    return b
end

--- Creates a TextBox
local function NewTextBox(parent, placeholder, size, pos, zindex)
    local box = Instance.new("TextBox")
    box.BackgroundColor3    = T.InputBG
    box.PlaceholderColor3   = T.InputPlaceholder
    box.PlaceholderText     = placeholder or "Enter text..."
    box.Text                = ""
    box.Size                = size or UDim2.new(1, 0, 0, 36)
    box.Position            = pos  or UDim2.fromOffset(0, 0)
    box.TextColor3          = T.InputText
    box.Font                = Enum.Font.Gotham
    box.TextSize            = 14
    box.ZIndex              = zindex or 3
    box.ClearTextOnFocus    = false
    box.TextXAlignment      = Enum.TextXAlignment.Left
    box.ClipsDescendants    = true
    local c = Instance.new("UICorner", box)
    c.CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke", box)
    stroke.Color     = T.InputBorder
    stroke.Thickness = 1.5
    local pad = Instance.new("UIPadding", box)
    pad.PaddingLeft = UDim.new(0, 10)
    box.Parent = parent

    -- Highlight border on focus
    box.Focused:Connect(function()
        Util.Tween(stroke, {Color = T.Accent, Thickness = 2}, 0.15)
    end)
    box.FocusLost:Connect(function()
        Util.Tween(stroke, {Color = T.InputBorder, Thickness = 1.5}, 0.15)
    end)

    return box
end

-- ─────────────────────────────────────────────
--  WINDOW CLASS
-- ─────────────────────────────────────────────
local Window = {}
Window.__index = Window

---@param title string
---@param subtitle string
---@param options table  {Width, Height, X, Y, Theme, MinimizeKey}
function Nova:CreateWindow(title, subtitle, options)
    self:Init()
    options = options or {}

    local theme = options.Theme
    if theme then self:SetTheme(theme) end

    -- Auto-scale to screen size (mobile-friendly)
    local screenW = workspace.CurrentCamera.ViewportSize.X
    local screenH = workspace.CurrentCamera.ViewportSize.Y
    local isMobile = screenW < 700

    local defaultW = isMobile and math.min(340, screenW - 20) or 560
    local defaultH = isMobile and math.min(320, screenH - 60) or 420

    local W = math.min(options.Width  or defaultW, screenW - 10)
    local H = math.min(options.Height or defaultH, screenH - 10)

    local posX = options.X or (screenW / 2 - W / 2)
    local posY = options.Y or (screenH / 2 - H / 2)

    local win = setmetatable({}, Window)
    win._id         = Util.UID()
    win._tabs       = {}
    win._activeTab  = nil
    win._visible    = true
    win._minimized  = false
    win._title      = title
    win._subtitle   = subtitle

    -- ── Main frame ──────────────────────────────────
    local frame = Instance.new("Frame")
    frame.Name              = "NovaWindow_" .. win._id
    frame.Size              = UDim2.fromOffset(W, H)
    frame.Position          = UDim2.fromOffset(posX, posY)
    frame.BackgroundColor3  = T.WindowBG
    frame.ClipsDescendants  = true
    frame.ZIndex            = 10
    local fCorner = Instance.new("UICorner", frame)
    fCorner.CornerRadius = UDim.new(0, 12)
    local fStroke = Instance.new("UIStroke", frame)
    fStroke.Color     = T.WindowBorder
    fStroke.Thickness = 1.5

    -- Drop shadow (cosmetic)
    local shadow = Instance.new("Frame")
    shadow.Name                  = "Shadow"
    shadow.Size                  = UDim2.new(1, 16, 1, 16)
    shadow.Position              = UDim2.fromOffset(-8, -8)
    shadow.BackgroundColor3      = T.Shadow
    shadow.BackgroundTransparency = 0.6
    shadow.ZIndex                = 9
    shadow.Parent                = frame
    local shadowCorner = Instance.new("UICorner", shadow)
    shadowCorner.CornerRadius = UDim.new(0, 16)

    frame.Parent = self._ScreenGui
    win._frame = frame

    -- ── Title bar ───────────────────────────────────
    local titleBar = Instance.new("Frame")
    titleBar.Name             = "TitleBar"
    titleBar.Size             = UDim2.new(1, 0, 0, 52)
    titleBar.BackgroundColor3 = T.TitleBar
    titleBar.ZIndex           = 11
    local tbCorner = Instance.new("UICorner", titleBar)
    tbCorner.CornerRadius = UDim.new(0, 12)
    -- Fill bottom corners
    local tbFill = Instance.new("Frame")
    tbFill.Size             = UDim2.new(1, 0, 0, 12)
    tbFill.Position         = UDim2.new(0, 0, 1, -12)
    tbFill.BackgroundColor3 = T.TitleBar
    tbFill.ZIndex           = 11
    tbFill.Parent = titleBar
    titleBar.Parent = frame

    -- Logo accent bar (left edge)
    local accentBar = Instance.new("Frame")
    accentBar.Size             = UDim2.fromOffset(4, 36)
    accentBar.Position         = UDim2.fromOffset(14, 8)
    accentBar.BackgroundColor3 = T.Accent
    accentBar.ZIndex           = 12
    local abCorner = Instance.new("UICorner", accentBar)
    abCorner.CornerRadius = UDim.new(1, 0)
    accentBar.Parent = titleBar

    -- Title text
    local titleLbl = NewLabel(titleBar, title, UDim2.new(1, -160, 0, 28),
        UDim2.fromOffset(28, 4), T.TitleText, Enum.Font.GothamBold, 17, 12)
    -- Subtitle text
    local subLbl = NewLabel(titleBar, subtitle or "", UDim2.new(1, -160, 0, 16),
        UDim2.fromOffset(28, 31), T.SubText, Enum.Font.Gotham, 12, 12)

    -- Window controls (minimize, close)
    local function WinBtn(color, xOff, symbol, action)
        local btn = Instance.new("TextButton")
        btn.Size             = UDim2.fromOffset(16, 16)
        btn.Position         = UDim2.new(1, xOff, 0.5, -8)
        btn.BackgroundColor3 = color
        btn.Text             = ""
        btn.ZIndex           = 13
        btn.AutoButtonColor  = false
        local c = Instance.new("UICorner", btn)
        c.CornerRadius = UDim.new(1, 0)
        local sym = NewLabel(btn, symbol, UDim2.fromScale(1,1),
            UDim2.fromOffset(0,0), Color3.new(0,0,0), Enum.Font.GothamBold, 10, 14)
        sym.TextXAlignment = Enum.TextXAlignment.Center
        sym.TextYAlignment = Enum.TextYAlignment.Center
        sym.TextTransparency = 1
        btn.MouseEnter:Connect(function()
            Util.Tween(btn, {BackgroundColor3 = color:Lerp(Color3.new(1,1,1), 0.2)}, 0.1)
            Util.Tween(sym, {TextTransparency = 0}, 0.1)
        end)
        btn.MouseLeave:Connect(function()
            Util.Tween(btn, {BackgroundColor3 = color}, 0.1)
            Util.Tween(sym, {TextTransparency = 1}, 0.1)
        end)
        btn.MouseButton1Click:Connect(action)
        btn.Parent = titleBar
        return btn
    end

    local _minimizeBtn = WinBtn(Util.HexToColor("#F1C40F"), -52, "—", function()
        win:ToggleMinimize()
    end)
    local _closeBtn = WinBtn(Util.HexToColor("#E74C3C"), -28, "✕", function()
        win:Destroy()
    end)

    -- Draggable via title bar
    MakeDraggable(titleBar, frame)

    -- ── Tab bar ─────────────────────────────────────
    local tabBar = Instance.new("Frame")
    tabBar.Name             = "TabBar"
    local tabBarW = isMobile and 100 or 140
    tabBar.Size             = UDim2.new(0, tabBarW, 1, -52)
    tabBar.Position         = UDim2.fromOffset(0, 52)
    tabBar.BackgroundColor3 = T.TabBar
    tabBar.ZIndex           = 11
    local tabLayout = Instance.new("UIListLayout", tabBar)
    tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
    tabLayout.Padding   = UDim.new(0, 4)
    local tabPad = Instance.new("UIPadding", tabBar)
    tabPad.PaddingTop    = UDim.new(0, 8)
    tabPad.PaddingBottom = UDim.new(0, 8)
    tabPad.PaddingLeft   = UDim.new(0, 8)
    tabPad.PaddingRight  = UDim.new(0, 8)
    tabBar.Parent = frame
    win._tabBar = tabBar

    -- Separator between tabbar and content
    local sep = Instance.new("Frame")
    sep.Size             = UDim2.new(0, 1, 1, -52)
    sep.Position         = UDim2.fromOffset(tabBarW, 52)
    sep.BackgroundColor3 = T.Separator
    sep.ZIndex           = 11
    sep.Parent           = frame

    -- ── Content area ────────────────────────────────
    local contentArea = Instance.new("Frame")
    contentArea.Name             = "ContentArea"
    contentArea.Size             = UDim2.new(1, -(tabBarW+1), 1, -52)
    contentArea.Position         = UDim2.fromOffset(tabBarW+1, 52)
    contentArea.BackgroundTransparency = 1
    contentArea.ClipsDescendants = true
    contentArea.ZIndex           = 11
    contentArea.Parent           = frame
    win._contentArea = contentArea

    -- ── Resize handle (bottom-right corner) ─────────
    local resizeHandle = Instance.new("TextButton")
    resizeHandle.Size              = UDim2.fromOffset(14, 14)
    resizeHandle.Position          = UDim2.new(1, -14, 1, -14)
    resizeHandle.BackgroundColor3  = T.Accent
    resizeHandle.Text              = ""
    resizeHandle.ZIndex            = 20
    resizeHandle.AutoButtonColor   = false
    resizeHandle.BackgroundTransparency = 0.6
    local rhCorner = Instance.new("UICorner", resizeHandle)
    rhCorner.CornerRadius = UDim.new(0, 3)
    resizeHandle.Parent = frame
    MakeResizable(resizeHandle, frame, isMobile and 280 or 380, isMobile and 220 or 280)

    -- ── Minimize key ─────────────────────────────────
    if options.MinimizeKey then
        table.insert(self.Connections, UserInputService.InputBegan:Connect(function(inp, gp)
            if not gp and inp.KeyCode == options.MinimizeKey then
                win:ToggleMinimize()
            end
        end))
    end

    -- Entrance animation
    frame.BackgroundTransparency = 1
    Util.Tween(frame, {BackgroundTransparency = 0}, 0.25)

    table.insert(Nova.Windows, win)
    return win
end

--- Toggle minimize state
function Window:ToggleMinimize()
    self._minimized = not self._minimized
    local h = self._minimized and 52 or (self._frame.AbsoluteSize.Y)
    -- Animate height (simulate via ClipDescendants)
    if self._minimized then
        Util.Tween(self._frame, {Size = UDim2.fromOffset(self._frame.AbsoluteSize.X, 52)}, 0.3)
    else
        Util.Tween(self._frame, {Size = UDim2.fromOffset(self._frame.AbsoluteSize.X, self._lastH or 420)}, 0.3)
    end
    if not self._minimized then
        self._lastH = self._frame.AbsoluteSize.Y
    end
end

--- Toggle window visibility
function Window:SetVisible(v)
    self._visible = v
    self._frame.Visible = v
end

--- Destroy this window
function Window:Destroy()
    Util.Tween(self._frame, {BackgroundTransparency = 1}, 0.2)
    task.delay(0.22, function()
        if self._frame then self._frame:Destroy() end
    end)
    for i, w in ipairs(Nova.Windows) do
        if w == self then table.remove(Nova.Windows, i) break end
    end
end

-- ─────────────────────────────────────────────
--  TAB CLASS
-- ─────────────────────────────────────────────
local Tab = {}
Tab.__index = Tab

---@param name string
---@param icon string  (optional emoji or text icon)
function Window:AddTab(name, icon)
    local win = self
    local tab = setmetatable({}, Tab)
    tab._id      = Util.UID()
    tab._name    = name
    tab._window  = win
    tab._visible = false
    tab._sections = {}

    -- Tab button in sidebar
    local btn = Instance.new("TextButton")
    btn.Name             = "Tab_" .. tab._id
    btn.Size             = UDim2.new(1, 0, 0, 36)
    btn.BackgroundColor3 = T.TabInactive
    btn.Text             = ""
    btn.ZIndex           = 12
    btn.AutoButtonColor  = false
    btn.LayoutOrder      = #win._tabs + 1
    local bCorner = Instance.new("UICorner", btn)
    bCorner.CornerRadius = UDim.new(0, 8)

    -- Icon
    if icon then
        local iLbl = NewLabel(btn, icon, UDim2.fromOffset(26, 26),
            UDim2.fromOffset(8, 5), T.TabTextInactive, Enum.Font.GothamBold, 14, 13)
        iLbl.TextXAlignment = Enum.TextXAlignment.Center
        tab._iconLbl = iLbl
    end

    -- Name label
    local nameOff = icon and 38 or 12
    local nameLbl = NewLabel(btn, name, UDim2.new(1, -(nameOff+8), 1, 0),
        UDim2.fromOffset(nameOff, 0), T.TabTextInactive, Enum.Font.GothamMedium, 14, 13)
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    tab._btnLabel = nameLbl
    tab._btn      = btn
    btn.Parent    = win._tabBar

    -- Active indicator bar (left edge)
    local indicator = Instance.new("Frame")
    indicator.Name             = "Indicator"
    indicator.Size             = UDim2.fromOffset(3, 0)
    indicator.Position         = UDim2.fromOffset(0, 8)
    indicator.BackgroundColor3 = T.Accent
    indicator.ZIndex           = 14
    local indCorner = Instance.new("UICorner", indicator)
    indCorner.CornerRadius = UDim.new(1, 0)
    indicator.Parent = btn
    tab._indicator = indicator

    -- Scroll frame for content
    local sf = Instance.new("ScrollingFrame")
    sf.Name                        = "TabContent_" .. tab._id
    sf.Size                        = UDim2.fromScale(1, 1)
    sf.BackgroundTransparency      = 1
    sf.ScrollBarThickness          = 4
    sf.ScrollBarImageColor3        = T.ScrollBar
    sf.BorderSizePixel             = 0
    sf.CanvasSize                  = UDim2.fromOffset(0, 0)
    sf.AutomaticCanvasSize         = Enum.AutomaticSize.Y
    sf.VerticalScrollBarPosition   = Enum.VerticalScrollBarPosition.Right
    sf.Visible                     = false
    sf.ZIndex                      = 12
    sf.Parent                      = win._contentArea
    tab._scrollFrame = sf

    local layout = Instance.new("UIListLayout", sf)
    layout.SortOrder              = Enum.SortOrder.LayoutOrder
    layout.Padding                = UDim.new(0, 10)
    local pad = Instance.new("UIPadding", sf)
    pad.PaddingLeft   = UDim.new(0, 12)
    pad.PaddingRight  = UDim.new(0, 12)
    pad.PaddingTop    = UDim.new(0, 12)
    pad.PaddingBottom = UDim.new(0, 12)

    -- Activate this tab
    local function Activate()
        if win._activeTab then
            local prev = win._activeTab
            Util.Tween(prev._btn, {BackgroundColor3 = T.TabInactive}, 0.18)
            Util.Tween(prev._btnLabel, {TextColor3 = T.TabTextInactive}, 0.18)
            Util.Tween(prev._indicator, {Size = UDim2.fromOffset(3, 0)}, 0.18)
            if prev._iconLbl then
                Util.Tween(prev._iconLbl, {TextColor3 = T.TabTextInactive}, 0.18)
            end
            prev._scrollFrame.Visible = false
        end
        win._activeTab = tab
        Util.Tween(btn, {BackgroundColor3 = T.TabActive:Lerp(T.TabBar, 0.7)}, 0.18)
        Util.Tween(nameLbl, {TextColor3 = T.TabText}, 0.18)
        Util.Tween(indicator, {Size = UDim2.fromOffset(3, 22)}, 0.2)
        if tab._iconLbl then
            Util.Tween(tab._iconLbl, {TextColor3 = T.Accent}, 0.18)
        end
        sf.Visible = true
    end

    btn.MouseButton1Click:Connect(Activate)

    btn.MouseEnter:Connect(function()
        if win._activeTab ~= tab then
            Util.Tween(btn, {BackgroundColor3 = T.TabInactive:Lerp(T.Accent, 0.08)}, 0.12)
        end
    end)
    btn.MouseLeave:Connect(function()
        if win._activeTab ~= tab then
            Util.Tween(btn, {BackgroundColor3 = T.TabInactive}, 0.12)
        end
    end)

    -- Auto-activate first tab
    if #win._tabs == 0 then
        Activate()
    end

    table.insert(win._tabs, tab)
    return tab
end

-- ─────────────────────────────────────────────
--  SECTION CLASS
-- ─────────────────────────────────────────────
local Section = {}
Section.__index = Section

---@param title string
---@param collapsed boolean
function Tab:AddSection(title, collapsed)
    local tab = self
    local sec = setmetatable({}, Section)
    sec._id         = Util.UID()
    sec._collapsed  = collapsed or false
    sec._tab        = tab
    sec._components = {}

    -- Container
    local container = Instance.new("Frame")
    container.Name             = "Section_" .. sec._id
    container.BackgroundColor3 = T.SectionBG
    container.Size             = UDim2.new(1, 0, 0, 0)
    container.AutomaticSize    = Enum.AutomaticSize.Y
    container.LayoutOrder      = #tab._sections + 1
    container.ZIndex           = 13
    container.ClipsDescendants = false
    local cCorner = Instance.new("UICorner", container)
    cCorner.CornerRadius = UDim.new(0, 10)
    local cStroke = Instance.new("UIStroke", container)
    cStroke.Color     = T.SectionBorder
    cStroke.Thickness = 1
    container.Parent = tab._scrollFrame
    sec._container = container

    -- Section header
    local header = Instance.new("TextButton")
    header.Name             = "Header"
    header.Size             = UDim2.new(1, 0, 0, 38)
    header.BackgroundTransparency = 1
    header.Text             = ""
    header.ZIndex           = 14
    header.AutoButtonColor  = false
    header.Parent           = container

    local titleLbl = NewLabel(header, title, UDim2.new(1, -40, 1, 0),
        UDim2.fromOffset(12, 0), T.SectionText, Enum.Font.GothamBold, 13, 15)

    -- Collapse arrow
    local arrow = NewLabel(header, "▾", UDim2.fromOffset(16, 16),
        UDim2.new(1, -28, 0.5, -8), T.SectionText, Enum.Font.GothamBold, 13, 15)
    arrow.TextXAlignment = Enum.TextXAlignment.Center

    -- Content holder (below header)
    local content = Instance.new("Frame")
    content.Name          = "Content"
    content.Size          = UDim2.new(1, 0, 0, 0)
    content.Position      = UDim2.fromOffset(0, 38)
    content.AutomaticSize = Enum.AutomaticSize.Y
    content.BackgroundTransparency = 1
    content.ClipsDescendants = false
    content.ZIndex        = 14
    local cLayout = Instance.new("UIListLayout", content)
    cLayout.SortOrder = Enum.SortOrder.LayoutOrder
    cLayout.Padding   = UDim.new(0, 8)
    local cPad = Instance.new("UIPadding", content)
    cPad.PaddingLeft   = UDim.new(0, 10)
    cPad.PaddingRight  = UDim.new(0, 10)
    cPad.PaddingBottom = UDim.new(0, 10)
    content.Parent = container
    sec._content = content

    -- Collapse / expand toggle
    local function SetCollapsed(v)
        sec._collapsed = v
        content.Visible = not v
        Util.Tween(arrow, {Rotation = v and -90 or 0}, 0.2)
    end

    header.MouseButton1Click:Connect(function()
        SetCollapsed(not sec._collapsed)
    end)

    if sec._collapsed then SetCollapsed(true) end

    table.insert(tab._sections, sec)
    return sec
end

-- ─────────────────────────────────────────────
--  SHARED COMPONENT WRAPPER
-- ─────────────────────────────────────────────

--- Each component is added to a section. If a tab is used directly,
--- a default section is lazily created.
local function GetContentParent(self)
    -- 'self' can be Tab or Section
    if getmetatable(self) == Section then
        return self._content, self._components
    else
        -- Tab: auto-section
        if not self._defaultSection then
            self._defaultSection = self:AddSection("", false)
            self._defaultSection._container.BackgroundTransparency = 1
            Instance.new("UIStroke", self._defaultSection._container).Thickness = 0
        end
        return self._defaultSection._content, self._defaultSection._components
    end
end

-- ─────────────────────────────────────────────
--  BUTTON COMPONENT
-- ─────────────────────────────────────────────

---@param text string
---@param callback function
---@param tooltip string  (optional)
function Section:AddButton(text, callback, tooltip)
    local parent, list = GetContentParent(self)
    local id = Util.UID()

    local wrap = Instance.new("Frame")
    wrap.Name             = "Button_" .. id
    wrap.Size             = UDim2.new(1, 0, 0, 38)
    wrap.BackgroundTransparency = 1
    wrap.LayoutOrder      = #list + 1
    wrap.ZIndex           = 15
    wrap.Parent           = parent

    local btn = NewButton(wrap, text, UDim2.fromScale(1, 1),
        UDim2.fromOffset(0, 0), T.ButtonBG, T.ButtonText,
        Enum.Font.GothamMedium, 14, 15)
    btn.ClipsDescendants = true

    -- Hover effect
    btn.MouseEnter:Connect(function()
        Util.Tween(btn, {BackgroundColor3 = T.ButtonBG:Lerp(T.Accent, 0.15)}, 0.15)
    end)
    btn.MouseLeave:Connect(function()
        Util.Tween(btn, {BackgroundColor3 = T.ButtonBG}, 0.15)
    end)

    -- Click ripple + callback
    btn.MouseButton1Click:Connect(function()
        local lpos = UserInputService:GetMouseLocation()
        local rel  = lpos - btn.AbsolutePosition
        Util.Ripple(btn, rel.X, rel.Y)
        Util.Tween(btn, {BackgroundColor3 = T.Accent}, 0.08)
        task.delay(0.08, function()
            Util.Tween(btn, {BackgroundColor3 = T.ButtonBG}, 0.2)
        end)
        if callback then Util.Safe(callback) end
    end)

    if tooltip then Nova:AttachTooltip(btn, tooltip) end
    table.insert(list, {type="button", instance=wrap, label=text})
    return wrap
end

-- Allow Tab to also call AddButton directly
Tab.AddButton    = Section.AddButton

-- ─────────────────────────────────────────────
--  TOGGLE COMPONENT
-- ─────────────────────────────────────────────

---@param text string
---@param default boolean
---@param callback function(value: boolean)
---@param tooltip string
function Section:AddToggle(text, default, callback, tooltip)
    local parent, list = GetContentParent(self)
    local id    = Util.UID()
    local state = default or false

    local wrap = Instance.new("Frame")
    wrap.Name             = "Toggle_" .. id
    wrap.Size             = UDim2.new(1, 0, 0, 38)
    wrap.BackgroundTransparency = 1
    wrap.LayoutOrder      = #list + 1
    wrap.ZIndex           = 15
    wrap.Parent           = parent

    -- Label
    local lbl = NewLabel(wrap, text, UDim2.new(1, -64, 1, 0),
        UDim2.fromOffset(0, 0), T.ButtonText, Enum.Font.GothamMedium, 14, 15)

    -- Track (background)
    local track = NewFrame(wrap, UDim2.fromOffset(48, 26),
        UDim2.new(1, -52, 0.5, -13), state and T.ToggleOn or T.ToggleOff, 13, 15)

    -- Knob
    local knob = NewFrame(track, UDim2.fromOffset(20, 20),
        state and UDim2.fromOffset(24, 3) or UDim2.fromOffset(4, 3),
        T.ToggleKnob, 10, 16)

    -- Drop shadow on knob
    local ks = Instance.new("UIStroke", knob)
    ks.Color     = Color3.new(0,0,0)
    ks.Thickness = 0.5
    ks.Transparency = 0.6

    local function SetState(v, fire)
        state = v
        Util.Tween(track, {BackgroundColor3 = v and T.ToggleOn or T.ToggleOff}, 0.2)
        Util.Tween(knob, {Position = v and UDim2.fromOffset(24, 3) or UDim2.fromOffset(4, 3)}, 0.2)
        if fire and callback then Util.Safe(callback, v) end
    end

    track.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            SetState(not state, true)
        end
    end)
    lbl.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            SetState(not state, true)
        end
    end)

    if tooltip then Nova:AttachTooltip(wrap, tooltip) end

    local api = {
        _wrap   = wrap,
        SetValue = function(_, v) SetState(v, false) end,
        GetValue = function(_)    return state end,
    }
    table.insert(list, {type="toggle", instance=wrap, api=api, label=text})
    return api
end
Tab.AddToggle = Section.AddToggle

-- ─────────────────────────────────────────────
--  SLIDER COMPONENT
-- ─────────────────────────────────────────────

---@param text string
---@param min number
---@param max number
---@param default number
---@param step number  (optional, for snapping)
---@param callback function(value: number)
---@param tooltip string
function Section:AddSlider(text, min, max, default, step, callback, tooltip)
    local parent, list = GetContentParent(self)
    local id  = Util.UID()
    min     = min     or 0
    max     = max     or 100
    default = default or min
    step    = step    or 0

    local value = Util.Clamp(default, min, max)

    local wrap = Instance.new("Frame")
    wrap.Name             = "Slider_" .. id
    wrap.Size             = UDim2.new(1, 0, 0, 52)
    wrap.BackgroundTransparency = 1
    wrap.LayoutOrder      = #list + 1
    wrap.ZIndex           = 15
    wrap.Parent           = parent

    -- Label + value display
    local lbl = NewLabel(wrap, text, UDim2.new(1, -60, 0, 20),
        UDim2.fromOffset(0, 0), T.ButtonText, Enum.Font.GothamMedium, 14, 15)
    local valLbl = NewLabel(wrap, tostring(value), UDim2.fromOffset(58, 20),
        UDim2.new(1, -58, 0, 0), T.Accent, Enum.Font.GothamBold, 14, 15)
    valLbl.TextXAlignment = Enum.TextXAlignment.Right

    -- Track
    local track = NewFrame(wrap, UDim2.new(1, 0, 0, 6),
        UDim2.fromOffset(0, 30), T.SliderBG, 3, 15)

    -- Fill
    local fill = NewFrame(track, UDim2.new(0, 0, 1, 0),
        UDim2.fromOffset(0, 0), T.SliderFill, 3, 16)

    -- Knob
    local knob = NewFrame(track, UDim2.fromOffset(16, 16),
        UDim2.fromOffset(0, -5), T.SliderKnob, 8, 17)
    local kStroke = Instance.new("UIStroke", knob)
    kStroke.Color     = T.Accent
    kStroke.Thickness = 2

    local function SetValue(v, fire)
        if step and step > 0 then
            v = math.round(v / step) * step
        end
        value = Util.Clamp(v, min, max)
        local pct = (value - min) / (max - min)

        -- Format number nicely
        local display = (step and step < 1)
            and string.format("%.2f", value)
            or  tostring(math.round(value))
        valLbl.Text = display

        Util.Tween(fill, {Size = UDim2.new(pct, 0, 1, 0)}, 0.08)
        Util.Tween(knob, {Position = UDim2.new(pct, -8, 0, -5)}, 0.08)
        if fire and callback then Util.Safe(callback, value) end
    end

    -- Initial position
    SetValue(value, false)

    -- Drag logic
    local dragging = false

    local function UpdateFromMouse(inputPos)
        local relX = inputPos.X - track.AbsolutePosition.X
        local pct  = Util.Clamp(relX / track.AbsoluteSize.X, 0, 1)
        SetValue(min + pct * (max - min), true)
    end

    track.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            UpdateFromMouse(inp.Position)
        end
    end)
    knob.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
        end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            UpdateFromMouse(inp.Position)
        end
    end)
    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)

    if tooltip then Nova:AttachTooltip(wrap, tooltip) end

    local api = {
        _wrap    = wrap,
        SetValue = function(_, v) SetValue(v, false) end,
        GetValue = function(_)    return value end,
    }
    table.insert(list, {type="slider", instance=wrap, api=api, label=text})
    return api
end
Tab.AddSlider = Section.AddSlider

-- ─────────────────────────────────────────────
--  TEXT INPUT COMPONENT
-- ─────────────────────────────────────────────

---@param text string
---@param placeholder string
---@param default string
---@param callback function(value: string)
---@param tooltip string
function Section:AddInput(text, placeholder, default, callback, tooltip)
    local parent, list = GetContentParent(self)
    local id = Util.UID()

    local wrap = Instance.new("Frame")
    wrap.Name             = "Input_" .. id
    wrap.Size             = UDim2.new(1, 0, 0, 62)
    wrap.BackgroundTransparency = 1
    wrap.LayoutOrder      = #list + 1
    wrap.ZIndex           = 15
    wrap.Parent           = parent

    NewLabel(wrap, text, UDim2.new(1, 0, 0, 20),
        UDim2.fromOffset(0, 0), T.ButtonText, Enum.Font.GothamMedium, 14, 15)

    local box = NewTextBox(wrap, placeholder, UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 24), 15)
    box.Text = default or ""

    box.FocusLost:Connect(function(enter)
        if callback then Util.Safe(callback, box.Text, enter) end
    end)

    if tooltip then Nova:AttachTooltip(wrap, tooltip) end

    local api = {
        _wrap    = wrap,
        SetValue = function(_, v) box.Text = tostring(v) end,
        GetValue = function(_)    return box.Text end,
    }
    table.insert(list, {type="input", instance=wrap, api=api, label=text})
    return api
end
Tab.AddInput = Section.AddInput

-- ─────────────────────────────────────────────
--  DROPDOWN COMPONENT (searchable)
-- ─────────────────────────────────────────────

---@param text string
---@param items table   Array of strings
---@param default string
---@param callback function(selected: string)
---@param tooltip string
function Section:AddDropdown(text, items, default, callback, tooltip)
    local parent, list = GetContentParent(self)
    local id = Util.UID()
    items   = items   or {}
    local selected = default or (items[1] or "Select...")
    local open = false

    local wrap = Instance.new("Frame")
    wrap.Name             = "Dropdown_" .. id
    wrap.Size             = UDim2.new(1, 0, 0, 62)
    wrap.BackgroundTransparency = 1
    wrap.LayoutOrder      = #list + 1
    wrap.ZIndex           = 15
    wrap.ClipsDescendants = false
    wrap.Parent           = parent

    NewLabel(wrap, text, UDim2.new(1, 0, 0, 20),
        UDim2.fromOffset(0, 0), T.ButtonText, Enum.Font.GothamMedium, 14, 15)

    -- Selected display button
    local selBtn = NewButton(wrap, "", UDim2.new(1, 0, 0, 36),
        UDim2.fromOffset(0, 24), T.DropdownBG, T.InputText,
        Enum.Font.GothamMedium, 14, 15)
    selBtn.TextXAlignment = Enum.TextXAlignment.Left
    local selPad = Instance.new("UIPadding", selBtn)
    selPad.PaddingLeft = UDim.new(0, 10)

    local selLbl = NewLabel(selBtn, selected, UDim2.new(1, -30, 1, 0),
        UDim2.fromOffset(0, 0), T.InputText, Enum.Font.GothamMedium, 14, 15)
    local arrowLbl = NewLabel(selBtn, "▾", UDim2.fromOffset(20, 36),
        UDim2.new(1, -22, 0, 0), T.SubText, Enum.Font.GothamBold, 13, 15)
    arrowLbl.TextXAlignment = Enum.TextXAlignment.Center

    local selStroke = Instance.new("UIStroke", selBtn)
    selStroke.Color     = T.InputBorder
    selStroke.Thickness = 1.5

    -- Dropdown panel (spawns over everything)
    local panelMaxH = 180
    local panel = Instance.new("Frame")
    panel.Name             = "DropPanel_" .. id
    panel.Size             = UDim2.new(1, 0, 0, 0)
    panel.Position         = UDim2.fromOffset(0, 62)
    panel.BackgroundColor3 = T.DropdownBG
    panel.ZIndex           = 50
    panel.ClipsDescendants = true
    panel.Visible          = false
    local pCorner = Instance.new("UICorner", panel)
    pCorner.CornerRadius = UDim.new(0, 8)
    local pStroke = Instance.new("UIStroke", panel)
    pStroke.Color     = T.InputBorder
    pStroke.Thickness = 1.5
    panel.Parent = wrap

    -- Search box inside panel
    local searchBox = Instance.new("TextBox")
    searchBox.Name              = "Search"
    searchBox.BackgroundColor3  = T.InputBG
    searchBox.PlaceholderColor3 = T.InputPlaceholder
    searchBox.PlaceholderText   = "Search..."
    searchBox.Text              = ""
    searchBox.Size              = UDim2.new(1, -16, 0, 30)
    searchBox.Position          = UDim2.fromOffset(8, 8)
    searchBox.TextColor3        = T.InputText
    searchBox.Font              = Enum.Font.Gotham
    searchBox.TextSize          = 13
    searchBox.ZIndex            = 51
    searchBox.ClearTextOnFocus  = false
    local sbCorner = Instance.new("UICorner", searchBox)
    sbCorner.CornerRadius = UDim.new(0, 6)
    local sbPad = Instance.new("UIPadding", searchBox)
    sbPad.PaddingLeft = UDim.new(0, 8)
    searchBox.Parent = panel

    -- Scrollable item list
    local itemScroll = Instance.new("ScrollingFrame")
    itemScroll.Size              = UDim2.new(1, 0, 1, -46)
    itemScroll.Position          = UDim2.fromOffset(0, 46)
    itemScroll.BackgroundTransparency = 1
    itemScroll.ScrollBarThickness = 3
    itemScroll.ScrollBarImageColor3 = T.ScrollBar
    itemScroll.CanvasSize        = UDim2.fromOffset(0, 0)
    itemScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    itemScroll.ZIndex            = 51
    itemScroll.Parent            = panel

    local itemLayout = Instance.new("UIListLayout", itemScroll)
    itemLayout.SortOrder = Enum.SortOrder.LayoutOrder
    local itemPad = Instance.new("UIPadding", itemScroll)
    itemPad.PaddingLeft   = UDim.new(0, 8)
    itemPad.PaddingRight  = UDim.new(0, 8)
    itemPad.PaddingBottom = UDim.new(0, 8)

    local function PopulateItems(filter)
        -- Clear existing items
        for _, c in ipairs(itemScroll:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        for i, item in ipairs(items) do
            if filter == "" or item:lower():find(filter:lower(), 1, true) then
                local itemBtn = Instance.new("TextButton")
                itemBtn.Name             = "Item_" .. i
                itemBtn.Size             = UDim2.new(1, 0, 0, 32)
                itemBtn.BackgroundColor3 = item == selected and T.DropdownItem or Color3.new(0,0,0)
                itemBtn.BackgroundTransparency = item == selected and 0 or 1
                itemBtn.Text             = ""
                itemBtn.ZIndex           = 52
                itemBtn.AutoButtonColor  = false
                itemBtn.LayoutOrder      = i
                local iCorner = Instance.new("UICorner", itemBtn)
                iCorner.CornerRadius = UDim.new(0, 6)
                local iLbl = NewLabel(itemBtn, item, UDim2.new(1, -8, 1, 0),
                    UDim2.fromOffset(8, 0), item == selected and T.Accent or T.InputText,
                    Enum.Font.GothamMedium, 13, 52)
                iLbl.TextXAlignment = Enum.TextXAlignment.Left

                itemBtn.MouseEnter:Connect(function()
                    Util.Tween(itemBtn, {BackgroundColor3 = T.DropdownHover, BackgroundTransparency = 0}, 0.1)
                end)
                itemBtn.MouseLeave:Connect(function()
                    local isSelected = (item == selected)
                    Util.Tween(itemBtn, {
                        BackgroundColor3 = T.DropdownItem,
                        BackgroundTransparency = isSelected and 0 or 1
                    }, 0.1)
                end)

                itemBtn.MouseButton1Click:Connect(function()
                    selected = item
                    selLbl.Text = item
                    open = false
                    Util.Tween(panel, {Size = UDim2.new(1, 0, 0, 0)}, 0.2)
                    Util.Tween(arrowLbl, {Rotation = 0}, 0.2)
                    task.delay(0.2, function() panel.Visible = false end)
                    if callback then Util.Safe(callback, selected) end
                    PopulateItems("")
                end)

                itemBtn.Parent = itemScroll
            end
        end
    end

    PopulateItems("")

    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        PopulateItems(searchBox.Text)
    end)

    -- Open / close
    selBtn.MouseButton1Click:Connect(function()
        open = not open
        if open then
            panel.Visible = true
            local targetH = math.min(panelMaxH, #items * 32 + 54)
            Util.Tween(panel, {Size = UDim2.new(1, 0, 0, targetH)}, 0.22)
            Util.Tween(arrowLbl, {Rotation = 180}, 0.22)
            searchBox.Text = ""
            PopulateItems("")
        else
            Util.Tween(panel, {Size = UDim2.new(1, 0, 0, 0)}, 0.18)
            Util.Tween(arrowLbl, {Rotation = 0}, 0.18)
            task.delay(0.2, function() panel.Visible = false end)
        end
    end)

    if tooltip then Nova:AttachTooltip(wrap, tooltip) end

    local api = {
        _wrap       = wrap,
        SetItems    = function(_, newItems)
            items = newItems
            PopulateItems("")
        end,
        SetValue    = function(_, v)
            selected = v
            selLbl.Text = v
            PopulateItems("")
        end,
        GetValue    = function(_) return selected end,
        AddItem     = function(_, item)
            table.insert(items, item)
            PopulateItems(searchBox.Text)
        end,
        RemoveItem  = function(_, item)
            for i, v in ipairs(items) do
                if v == item then table.remove(items, i) break end
            end
            PopulateItems(searchBox.Text)
        end,
    }
    table.insert(list, {type="dropdown", instance=wrap, api=api, label=text})
    return api
end
Tab.AddDropdown = Section.AddDropdown

-- ─────────────────────────────────────────────
--  KEYBIND COMPONENT
-- ─────────────────────────────────────────────

---@param text string
---@param default Enum.KeyCode
---@param callback function(key: Enum.KeyCode)
---@param tooltip string
function Section:AddKeybind(text, default, callback, tooltip)
    local parent, list = GetContentParent(self)
    local id   = Util.UID()
    local key  = default or Enum.KeyCode.Unknown
    local listening = false

    local wrap = Instance.new("Frame")
    wrap.Name             = "Keybind_" .. id
    wrap.Size             = UDim2.new(1, 0, 0, 38)
    wrap.BackgroundTransparency = 1
    wrap.LayoutOrder      = #list + 1
    wrap.ZIndex           = 15
    wrap.Parent           = parent

    NewLabel(wrap, text, UDim2.new(1, -110, 1, 0),
        UDim2.fromOffset(0, 0), T.ButtonText, Enum.Font.GothamMedium, 14, 15)

    local keyBtn = NewButton(wrap, key.Name, UDim2.fromOffset(100, 30),
        UDim2.new(1, -104, 0.5, -15), T.InputBG, T.Accent,
        Enum.Font.GothamBold, 13, 15)
    local kStroke = Instance.new("UIStroke", keyBtn)
    kStroke.Color     = T.Accent
    kStroke.Thickness = 1.5

    local function SetKey(k)
        key = k
        keyBtn.Text = k.Name
        listening   = false
        Util.Tween(keyBtn, {BackgroundColor3 = T.InputBG}, 0.15)
        Util.Tween(kStroke, {Color = T.Accent}, 0.15)
        -- Register global callback
        Nova.ActiveKeybinds[id] = {key = k, callback = callback}
    end

    keyBtn.MouseButton1Click:Connect(function()
        if listening then
            listening = false
            keyBtn.Text = key.Name
            Util.Tween(keyBtn, {BackgroundColor3 = T.InputBG}, 0.15)
        else
            listening = true
            keyBtn.Text = "Press key..."
            Util.Tween(keyBtn, {BackgroundColor3 = T.Accent:Lerp(T.InputBG, 0.5)}, 0.15)
        end
    end)

    -- Global key listener
    table.insert(Nova.Connections, UserInputService.InputBegan:Connect(function(inp, gp)
        if listening and not gp then
            if inp.UserInputType == Enum.UserInputType.Keyboard then
                SetKey(inp.KeyCode)
                if callback then Util.Safe(callback, inp.KeyCode) end
            end
        elseif not listening and Nova.ActiveKeybinds[id] then
            if inp.UserInputType == Enum.UserInputType.Keyboard
                and inp.KeyCode == Nova.ActiveKeybinds[id].key then
                if Nova.ActiveKeybinds[id].callback then
                    Util.Safe(Nova.ActiveKeybinds[id].callback, inp.KeyCode)
                end
            end
        end
    end))

    SetKey(key)

    if tooltip then Nova:AttachTooltip(wrap, tooltip) end

    local api = {
        _wrap    = wrap,
        SetKey   = function(_, k) SetKey(k) end,
        GetKey   = function(_)    return key end,
    }
    table.insert(list, {type="keybind", instance=wrap, api=api, label=text})
    return api
end
Tab.AddKeybind = Section.AddKeybind

-- ─────────────────────────────────────────────
--  COLOR PICKER COMPONENT
-- ─────────────────────────────────────────────

---@param text string
---@param default Color3
---@param callback function(color: Color3)
---@param tooltip string
function Section:AddColorPicker(text, default, callback, tooltip)
    local parent, list = GetContentParent(self)
    local id    = Util.UID()
    local color = default or Color3.new(1, 0, 0)
    local open  = false

    -- H, S, V decomposition
    local h, s, v = Color3.toHSV(color)

    local wrap = Instance.new("Frame")
    wrap.Name             = "ColorPicker_" .. id
    wrap.Size             = UDim2.new(1, 0, 0, 38)
    wrap.BackgroundTransparency = 1
    wrap.LayoutOrder      = #list + 1
    wrap.ZIndex           = 15
    wrap.ClipsDescendants = false
    wrap.Parent           = parent

    NewLabel(wrap, text, UDim2.new(1, -60, 1, 0),
        UDim2.fromOffset(0, 0), T.ButtonText, Enum.Font.GothamMedium, 14, 15)

    -- Color swatch
    local swatch = Instance.new("TextButton")
    swatch.Name             = "Swatch"
    swatch.Size             = UDim2.fromOffset(50, 28)
    swatch.Position         = UDim2.new(1, -54, 0.5, -14)
    swatch.BackgroundColor3 = color
    swatch.Text             = ""
    swatch.ZIndex           = 15
    swatch.AutoButtonColor  = false
    local swCorner = Instance.new("UICorner", swatch)
    swCorner.CornerRadius = UDim.new(0, 6)
    local swStroke = Instance.new("UIStroke", swatch)
    swStroke.Color     = T.InputBorder
    swStroke.Thickness = 1.5
    swatch.Parent = wrap

    -- Picker panel
    local panel = NewFrame(wrap, UDim2.fromOffset(260, 0),
        UDim2.new(1, -264, 1, 4), T.DropdownBG, 10, 50)
    local pStroke = Instance.new("UIStroke", panel)
    pStroke.Color     = T.InputBorder
    pStroke.Thickness = 1.5
    panel.Visible = false
    panel.AutomaticSize = Enum.AutomaticSize.Y
    panel.ClipsDescendants = false

    local pPad = Instance.new("UIPadding", panel)
    pPad.PaddingAll = UDim.new(0, 10)

    -- SV gradient square
    local svSquare = Instance.new("ImageLabel")
    svSquare.Name              = "SVSquare"
    svSquare.Size              = UDim2.new(1, 0, 0, 140)
    svSquare.BackgroundColor3  = Color3.fromHSV(h, 1, 1)
    svSquare.Image             = "rbxassetid://4155801252"  -- saturation/value gradient overlay
    svSquare.ZIndex            = 51
    svSquare.ImageColor3       = Color3.new(1,1,1)
    local svCorner = Instance.new("UICorner", svSquare)
    svCorner.CornerRadius = UDim.new(0, 6)
    svSquare.Parent = panel

    -- SV knob
    local svKnob = Instance.new("Frame")
    svKnob.Size             = UDim2.fromOffset(12, 12)
    svKnob.AnchorPoint      = Vector2.new(0.5, 0.5)
    svKnob.BackgroundColor3 = Color3.new(1,1,1)
    svKnob.ZIndex           = 52
    local svKCorner = Instance.new("UICorner", svKnob)
    svKCorner.CornerRadius = UDim.new(1, 0)
    local svKStroke = Instance.new("UIStroke", svKnob)
    svKStroke.Color     = Color3.new(0,0,0)
    svKStroke.Thickness = 1.5
    svKnob.Parent = svSquare

    -- Hue slider (rainbow strip)
    local hueSlider = Instance.new("ImageLabel")
    hueSlider.Name             = "HueSlider"
    hueSlider.Size             = UDim2.new(1, 0, 0, 16)
    hueSlider.Position         = UDim2.fromOffset(0, 148)
    hueSlider.BackgroundColor3 = Color3.new(1,1,1)
    hueSlider.Image            = "rbxassetid://4155801252"  -- hue rainbow
    hueSlider.ZIndex           = 51
    -- We'll draw it manually with a gradient
    local hGradient = Instance.new("UIGradient", hueSlider)
    hGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromHSV(0,   1, 1)),
        ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
        ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
        ColorSequenceKeypoint.new(0.50, Color3.fromHSV(0.50, 1, 1)),
        ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)),
        ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
        ColorSequenceKeypoint.new(1,   Color3.fromHSV(1,   1, 1)),
    })
    local hCorner = Instance.new("UICorner", hueSlider)
    hCorner.CornerRadius = UDim.new(0, 4)
    hueSlider.Parent = panel

    -- Hue knob
    local hKnob = Instance.new("Frame")
    hKnob.Size             = UDim2.fromOffset(6, 20)
    hKnob.AnchorPoint      = Vector2.new(0.5, 0.5)
    hKnob.BackgroundColor3 = Color3.new(1,1,1)
    hKnob.ZIndex           = 52
    hKnob.Position         = UDim2.new(h, 0, 0.5, 0)
    local hKCorner = Instance.new("UICorner", hKnob)
    hKCorner.CornerRadius = UDim.new(0, 3)
    local hKStroke = Instance.new("UIStroke", hKnob)
    hKStroke.Color     = Color3.new(0,0,0)
    hKStroke.Thickness = 1
    hKnob.Parent = hueSlider

    -- Hex input
    local hexBox = NewTextBox(panel, "#RRGGBB",
        UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 172), 51)
    hexBox.Text = Util.ColorToHex(color)

    -- Result preview
    local preview = NewFrame(panel, UDim2.fromOffset(0, 28),
        UDim2.fromOffset(0, 208), color, 6, 51)
    preview.Size = UDim2.new(1, 0, 0, 28)

    local function UpdateColor(newH, newS, newV)
        h, s, v = newH, newS, newV
        color = Color3.fromHSV(h, s, v)
        swatch.BackgroundColor3 = color
        preview.BackgroundColor3 = color
        svSquare.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        hexBox.Text = Util.ColorToHex(color)
        -- Move SV knob
        svKnob.Position = UDim2.new(s, 0, 1 - v, 0)
        -- Move hue knob
        hKnob.Position  = UDim2.new(h, 0, 0.5, 0)
        if callback then Util.Safe(callback, color) end
    end

    -- SV square drag
    local svDragging = false
    svSquare.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            svDragging = true
            local relX = Util.Clamp((inp.Position.X - svSquare.AbsolutePosition.X) / svSquare.AbsoluteSize.X, 0, 1)
            local relY = Util.Clamp((inp.Position.Y - svSquare.AbsolutePosition.Y) / svSquare.AbsoluteSize.Y, 0, 1)
            UpdateColor(h, relX, 1 - relY)
        end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if svDragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local relX = Util.Clamp((inp.Position.X - svSquare.AbsolutePosition.X) / svSquare.AbsoluteSize.X, 0, 1)
            local relY = Util.Clamp((inp.Position.Y - svSquare.AbsolutePosition.Y) / svSquare.AbsoluteSize.Y, 0, 1)
            UpdateColor(h, relX, 1 - relY)
        end
    end)
    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            svDragging = false
        end
    end)

    -- Hue slider drag
    local hueDragging = false
    hueSlider.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            hueDragging = true
            local relX = Util.Clamp((inp.Position.X - hueSlider.AbsolutePosition.X) / hueSlider.AbsoluteSize.X, 0, 1)
            UpdateColor(relX, s, v)
        end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if hueDragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local relX = Util.Clamp((inp.Position.X - hueSlider.AbsolutePosition.X) / hueSlider.AbsoluteSize.X, 0, 1)
            UpdateColor(relX, s, v)
        end
    end)
    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            hueDragging = false
        end
    end)

    -- Hex box commit
    hexBox.FocusLost:Connect(function()
        local ok, c = pcall(Util.HexToColor, hexBox.Text)
        if ok then
            local nh, ns, nv = Color3.toHSV(c)
            UpdateColor(nh, ns, nv)
        else
            hexBox.Text = Util.ColorToHex(color)
        end
    end)

    UpdateColor(h, s, v)

    -- Toggle panel
    swatch.MouseButton1Click:Connect(function()
        open = not open
        panel.Visible = open
    end)

    if tooltip then Nova:AttachTooltip(wrap, tooltip) end

    local api = {
        _wrap    = wrap,
        SetValue = function(_, c)
            local nh, ns, nv = Color3.toHSV(c)
            UpdateColor(nh, ns, nv)
        end,
        GetValue = function(_) return color end,
    }
    table.insert(list, {type="colorpicker", instance=wrap, api=api, label=text})
    return api
end
Tab.AddColorPicker = Section.AddColorPicker

-- ─────────────────────────────────────────────
--  LABEL / PARAGRAPH COMPONENT
-- ─────────────────────────────────────────────

---@param text string  (supports RichText tags)
---@param color Color3
function Section:AddLabel(text, color)
    local parent, list = GetContentParent(self)
    local id = Util.UID()

    local lbl = Instance.new("TextLabel")
    lbl.Name             = "Label_" .. id
    lbl.Size             = UDim2.new(1, 0, 0, 0)
    lbl.AutomaticSize    = Enum.AutomaticSize.Y
    lbl.BackgroundTransparency = 1
    lbl.TextColor3       = color or T.SubText
    lbl.Font             = Enum.Font.Gotham
    lbl.TextSize         = 13
    lbl.Text             = text
    lbl.TextWrapped      = true
    lbl.RichText         = true
    lbl.TextXAlignment   = Enum.TextXAlignment.Left
    lbl.ZIndex           = 15
    lbl.LayoutOrder      = #list + 1
    lbl.Parent           = parent

    local api = {
        _instance = lbl,
        SetText   = function(_, t) lbl.Text = t end,
        SetColor  = function(_, c) lbl.TextColor3 = c end,
    }
    table.insert(list, {type="label", instance=lbl, api=api})
    return api
end
Tab.AddLabel = Section.AddLabel

-- ─────────────────────────────────────────────
--  SEPARATOR / DIVIDER
-- ─────────────────────────────────────────────

function Section:AddSeparator()
    local parent, list = GetContentParent(self)
    local id = Util.UID()

    local sep = Instance.new("Frame")
    sep.Name             = "Sep_" .. id
    sep.Size             = UDim2.new(1, 0, 0, 1)
    sep.BackgroundColor3 = T.Separator
    sep.BorderSizePixel  = 0
    sep.ZIndex           = 15
    sep.LayoutOrder      = #list + 1
    sep.Parent           = parent
    table.insert(list, {type="separator", instance=sep})
    return sep
end
Tab.AddSeparator = Section.AddSeparator

-- ─────────────────────────────────────────────
--  NOTIFICATION SYSTEM
-- ─────────────────────────────────────────────

local NOTIF_TYPES = {
    info    = function() return T.NotifInfo,    "ℹ" end,
    success = function() return T.NotifSuccess, "✓" end,
    warning = function() return T.NotifWarning, "⚠" end,
    error   = function() return T.NotifError,   "✕" end,
}

---@param title string
---@param message string
---@param notifType string   "info"|"success"|"warning"|"error"
---@param duration number    seconds (default 4)
function Nova:Notify(title, message, notifType, duration)
    self:Init()
    notifType = notifType or "info"
    duration  = duration  or 4

    local accentColor, icon
    if NOTIF_TYPES[notifType] then
        accentColor, icon = NOTIF_TYPES[notifType]()
    else
        accentColor, icon = T.NotifInfo, "ℹ"
    end

    local id = Util.UID()

    -- Card
    local card = Instance.new("Frame")
    card.Name             = "Notif_" .. id
    card.Size             = UDim2.fromOffset(300, 0)
    card.AutomaticSize    = Enum.AutomaticSize.Y
    card.BackgroundColor3 = T.NotifBG
    card.ZIndex           = 500
    card.LayoutOrder      = #Nova.Notifications + 1
    local cCorner = Instance.new("UICorner", card)
    cCorner.CornerRadius = UDim.new(0, 10)
    local cStroke = Instance.new("UIStroke", card)
    cStroke.Color     = accentColor
    cStroke.Thickness = 1.5

    -- Left accent bar
    local aBar = Instance.new("Frame")
    aBar.Size             = UDim2.fromOffset(3, 0)
    aBar.Position         = UDim2.fromOffset(0, 0)
    aBar.BackgroundColor3 = accentColor
    aBar.ZIndex           = 501
    aBar.AutomaticSize    = Enum.AutomaticSize.Y
    local abCorner = Instance.new("UICorner", aBar)
    abCorner.CornerRadius = UDim.new(0, 3)
    aBar.Parent = card

    -- Icon
    local iconLbl = NewLabel(card, icon, UDim2.fromOffset(24, 24),
        UDim2.fromOffset(12, 14), accentColor, Enum.Font.GothamBold, 16, 501)
    iconLbl.TextXAlignment = Enum.TextXAlignment.Center

    -- Title
    local titleLbl = NewLabel(card, title, UDim2.new(1, -70, 0, 20),
        UDim2.fromOffset(42, 10), T.NotifText, Enum.Font.GothamBold, 14, 501)
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left

    -- Message
    local msgLbl = Instance.new("TextLabel")
    msgLbl.Name             = "Msg"
    msgLbl.Size             = UDim2.new(1, -52, 0, 0)
    msgLbl.Position         = UDim2.fromOffset(42, 30)
    msgLbl.AutomaticSize    = Enum.AutomaticSize.Y
    msgLbl.BackgroundTransparency = 1
    msgLbl.TextColor3       = T.SubText
    msgLbl.Font             = Enum.Font.Gotham
    msgLbl.TextSize         = 12
    msgLbl.Text             = message
    msgLbl.TextWrapped      = true
    msgLbl.RichText         = true
    msgLbl.TextXAlignment   = Enum.TextXAlignment.Left
    msgLbl.ZIndex           = 501
    msgLbl.Parent = card

    -- Bottom padding
    local bPad = Instance.new("Frame")
    bPad.Size             = UDim2.new(1, 0, 0, 10)
    bPad.BackgroundTransparency = 1
    bPad.ZIndex           = 501
    bPad.Parent           = card

    -- Progress bar
    local progBG = Instance.new("Frame")
    progBG.Name             = "ProgBG"
    progBG.Size             = UDim2.new(1, -6, 0, 2)
    progBG.Position         = UDim2.new(0, 3, 1, -3)
    progBG.BackgroundColor3 = T.Separator
    progBG.ZIndex           = 502
    progBG.Parent           = card

    local prog = Instance.new("Frame")
    prog.Size             = UDim2.fromScale(1, 1)
    prog.BackgroundColor3 = accentColor
    prog.ZIndex           = 503
    prog.Parent           = progBG

    -- Close button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size             = UDim2.fromOffset(20, 20)
    closeBtn.Position         = UDim2.new(1, -26, 0, 6)
    closeBtn.BackgroundTransparency = 1
    closeBtn.Text             = "✕"
    closeBtn.TextColor3       = T.SubText
    closeBtn.Font             = Enum.Font.GothamBold
    closeBtn.TextSize         = 12
    closeBtn.ZIndex           = 502
    closeBtn.AutoButtonColor  = false
    closeBtn.Parent           = card

    card.Parent = Nova._NotifHolder

    -- Entrance slide animation
    card.Position = UDim2.fromOffset(30, 0)
    card.BackgroundTransparency = 1
    Util.Tween(card, {BackgroundTransparency = 0, Position = UDim2.fromOffset(0, 0)}, 0.3,
        Enum.EasingStyle.Back, Enum.EasingDirection.Out)

    -- Progress countdown
    Util.Tween(prog, {Size = UDim2.fromScale(0, 1)}, duration, Enum.EasingStyle.Linear)

    table.insert(Nova.Notifications, {id=id, card=card})

    local function Dismiss()
        Util.Tween(card, {BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 0)}, 0.25)
        task.delay(0.27, function()
            if card and card.Parent then card:Destroy() end
        end)
        for i, n in ipairs(Nova.Notifications) do
            if n.id == id then table.remove(Nova.Notifications, i) break end
        end
    end

    closeBtn.MouseButton1Click:Connect(Dismiss)
    task.delay(duration, Dismiss)

    return {Dismiss = Dismiss}
end

-- ─────────────────────────────────────────────
--  CONFIG SAVE / LOAD
-- ─────────────────────────────────────────────

---@param name string   filename (no extension)
function Nova:SaveConfig(name)
    local data = {}
    for _, win in ipairs(self.Windows) do
        for _, tab in ipairs(win._tabs) do
            for _, sec in ipairs(tab._sections) do
                for _, comp in ipairs(sec._components) do
                    if comp.api and comp.api.GetValue then
                        local key = win._title .. "|" .. tab._name .. "|" .. comp.label
                        local val = comp.api:GetValue()
                        if type(val) == "Color3" then
                            val = {type="Color3", r=val.R, g=val.G, b=val.B}
                        elseif type(val) == "EnumItem" then
                            val = {type="KeyCode", name=val.Name}
                        end
                        data[key] = val
                    end
                end
            end
        end
    end

    local ok, json = pcall(HttpService.JSONEncode, HttpService, data)
    if not ok then
        warn("[Nova] Config encode failed:", json)
        return
    end

    -- Executor save methods (try multiple APIs)
    local saved = false
    if writefile then
        pcall(function() writefile("nova_" .. name .. ".json", json) saved = true end)
    end
    if not saved and saveinstance then
        warn("[Nova] writefile unavailable. Cannot save config.")
    end

    self:Notify("Config Saved", "Saved as nova_" .. name .. ".json", "success", 3)
end

---@param name string
function Nova:LoadConfig(name)
    local content
    if readfile then
        local ok, data = pcall(readfile, "nova_" .. name .. ".json")
        if ok then content = data end
    end

    if not content then
        self:Notify("Config Load Failed", "File not found: nova_" .. name .. ".json", "error", 4)
        return
    end

    local ok, data = pcall(HttpService.JSONDecode, HttpService, content)
    if not ok then
        self:Notify("Config Load Failed", "JSON parse error", "error", 4)
        return
    end

    for _, win in ipairs(self.Windows) do
        for _, tab in ipairs(win._tabs) do
            for _, sec in ipairs(tab._sections) do
                for _, comp in ipairs(sec._components) do
                    if comp.api and comp.api.SetValue then
                        local key = win._title .. "|" .. tab._name .. "|" .. comp.label
                        if data[key] ~= nil then
                            local val = data[key]
                            if type(val) == "table" then
                                if val.type == "Color3" then
                                    val = Color3.new(val.r, val.g, val.b)
                                elseif val.type == "KeyCode" then
                                    val = Enum.KeyCode[val.name] or Enum.KeyCode.Unknown
                                end
                            end
                            pcall(comp.api.SetValue, comp.api, val)
                        end
                    end
                end
            end
        end
    end

    self:Notify("Config Loaded", "Loaded nova_" .. name .. ".json", "success", 3)
end

-- ─────────────────────────────────────────────
--  CLEANUP
-- ─────────────────────────────────────────────

--- Destroy all Nova UI and disconnect connections
function Nova:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    self.ActiveKeybinds = {}

    if self._ScreenGui and self._ScreenGui.Parent then
        self._ScreenGui:Destroy()
        self._ScreenGui = nil
    end

    self.Windows = {}
    self.Notifications = {}
end

-- ─────────────────────────────────────────────
--  CONVENIENCE SHORTHAND
-- ─────────────────────────────────────────────

-- Let Tab proxy AddButton etc. to the default section
for _, methodName in ipairs({"AddButton","AddToggle","AddSlider",
    "AddInput","AddDropdown","AddKeybind","AddColorPicker",
    "AddLabel","AddSeparator"}) do
    if not Tab[methodName] then
        Tab[methodName] = function(self, ...)
            if not self._defaultSection then
                self._defaultSection = self:AddSection("", false)
                self._defaultSection._container.BackgroundTransparency = 1
                local st = Instance.new("UIStroke", self._defaultSection._container)
                st.Thickness = 0
            end
            return self._defaultSection[methodName](self._defaultSection, ...)
        end
    end
end

return Nova

--[[
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  USAGE GUIDE
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  -- Load the library
  local Nova = loadstring(game:HttpGet("..."))()
  -- OR if local:
  local Nova = require(script.NovaUI)

  ── THEME ──────────────────────────────────────
  Nova:SetTheme("Dark")    -- "Dark" | "Light" | "Neon"
  Nova:SetTheme({          -- Custom (merges with Dark)
      Accent = Color3.fromRGB(255, 85, 51),
  })

  ── WINDOW ─────────────────────────────────────
  local Window = Nova:CreateWindow("My Tool", "v1.0", {
      Width = 580,
      Height = 440,
      MinimizeKey = Enum.KeyCode.RightControl,
      Theme = "Dark",
  })

  ── TABS ───────────────────────────────────────
  local HomeTab    = Window:AddTab("Home",     "🏠")
  local SettingTab = Window:AddTab("Settings", "⚙")

  ── SECTIONS ───────────────────────────────────
  local Combat = HomeTab:AddSection("Combat")
  local Visual = HomeTab:AddSection("Visuals", true)  -- collapsed

  ── BUTTON ─────────────────────────────────────
  Combat:AddButton("Kill Aura", function()
      print("Kill Aura activated")
  end, "Click to toggle Kill Aura")

  ── TOGGLE ─────────────────────────────────────
  local espToggle = Combat:AddToggle("ESP", false, function(v)
      print("ESP:", v)
  end)
  espToggle:SetValue(true)   -- programmatic set
  print(espToggle:GetValue())

  ── SLIDER ─────────────────────────────────────
  local speedSlider = Combat:AddSlider("Walk Speed", 0, 100, 16, 1, function(v)
      game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = v
  end)

  ── TEXT INPUT ─────────────────────────────────
  local nameInput = Combat:AddInput("Player Name", "Enter name...", "", function(v)
      print("Targeting:", v)
  end)

  ── DROPDOWN ───────────────────────────────────
  local teamDrop = Combat:AddDropdown("Team", {"Red","Blue","Green"}, "Red", function(v)
      print("Selected team:", v)
  end)
  teamDrop:AddItem("Yellow")
  teamDrop:RemoveItem("Green")

  ── KEYBIND ────────────────────────────────────
  Combat:AddKeybind("Toggle UI", Enum.KeyCode.RightShift, function(key)
      print("Pressed:", key.Name)
  end)

  ── COLOR PICKER ───────────────────────────────
  Visual:AddColorPicker("ESP Color", Color3.fromRGB(255,0,0), function(c)
      print("Color:", c)
  end)

  ── LABEL / RICH TEXT ──────────────────────────
  HomeTab:AddLabel('<b>Nova UI</b> <font color="#5B72FF">v2.0</font> loaded!')

  ── SEPARATOR ──────────────────────────────────
  Combat:AddSeparator()

  ── NOTIFICATIONS ──────────────────────────────
  Nova:Notify("Hello!", "Nova loaded successfully.", "success", 5)
  Nova:Notify("Warning", "High ping detected.", "warning")
  Nova:Notify("Error", "Script failed to inject.", "error", 6)
  Nova:Notify("Info", "Press RShift to toggle UI.", "info")

  ── CONFIG SAVE / LOAD ─────────────────────────
  Nova:SaveConfig("my_config")   -- writes nova_my_config.json
  Nova:LoadConfig("my_config")   -- restores all widget values

  ── CLEANUP ────────────────────────────────────
  Nova:Destroy()   -- removes all GUI and disconnects

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
]]
