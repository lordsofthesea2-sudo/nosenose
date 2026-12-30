local CONFIG = {
    ENABLED_KEY = Enum.KeyCode.RightShift,
    AIM_MODE = "Toggle",
    HOLD_KEY = Enum.KeyCode.Q,
    FOV_RADIUS = 120,
    SMOOTHNESS = 0.25,
    AIM_PART = "Head",
    TEAM_CHECK = true,
    WALL_CHECK = true,
    TARGET_MODE = "Center",
    MAX_DISTANCE = 500,
    PREDICTION = false,
    PREDICTION_FACTOR = 0.12,
    FOV_COLOR = Color3.fromRGB(255, 255, 255),
    FOV_THICKNESS = 2,
    FOV_TRANSPARENCY = 0.85,
    FOV_FILLED = false,
    START_ENABLED = false,
    TOUCH_CONTROLS = true,
    BACKGROUND_FILE = "lasquintilizas.jpg",
    BACKGROUND_DATA = "",
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    return
end

local environment = getgenv()
local previous = environment.LasQuintillizasAimbots or environment.RivalsAimbot
if type(previous) == "table" and type(previous.Destroy) == "function" then
    pcall(previous.Destroy)
end

local state = {
    Config = CONFIG,
    Script = script,
    Enabled = CONFIG.START_ENABLED,
    Active = false,
}
local connections = {}
local destroyed = false
local holding = false
local touchHolding = false
local holdInput
local toggleButton, holdButton
local circle, gui, frame, stroke, background
local lastWarning = -math.huge
local backgroundAsset

local function decodeBase64(encoded)
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local lookup = {}
    for index = 1, #alphabet do
        lookup[string.byte(alphabet, index)] = index - 1
    end
    local output = table.create(math.ceil(#encoded / 4))
    for index = 1, #encoded, 4 do
        local a = lookup[string.byte(encoded, index)]
        local b = lookup[string.byte(encoded, index + 1)]
        local c = lookup[string.byte(encoded, index + 2)]
        local d = lookup[string.byte(encoded, index + 3)]
        if a == nil or b == nil then
            error("Imagen base64 inválida")
        end
        local value = a * 262144 + b * 4096 + (c or 0) * 64 + (d or 0)
        local first = math.floor(value / 65536) % 256
        local second = math.floor(value / 256) % 256
        local third = value % 256
        if c == nil then
            output[#output + 1] = string.char(first)
        elseif d == nil then
            output[#output + 1] = string.char(first, second)
        else
            output[#output + 1] = string.char(first, second, third)
        end
    end
    return table.concat(output)
end

do
    local ok, result = pcall(function()
        local registerAsset = getcustomasset or getsynasset
        if type(registerAsset) ~= "function" then
            error("El executor no ofrece getcustomasset ni getsynasset")
        end
        if #CONFIG.BACKGROUND_DATA > 0 then
            if type(writefile) ~= "function" then
                error("El executor no ofrece writefile para guardar el fondo incluido")
            end
            writefile(CONFIG.BACKGROUND_FILE, decodeBase64(CONFIG.BACKGROUND_DATA))
        end
        return registerAsset(CONFIG.BACKGROUND_FILE)
    end)
    if ok and type(result) == "string" then
        backgroundAsset = result
    else
        warn("[LasQuintillizasAimbots] Fondo no disponible: " .. tostring(result))
    end
end

local function numberOr(value, fallback, minimum, maximum)
    if type(value) ~= "number" or value ~= value then
        return fallback
    end
    return math.clamp(value, minimum, maximum)
end

local function removeDrawing()
    if circle then
        local old = circle
        circle = nil
        pcall(function()
            old:Remove()
        end)
    end
end

local function createGui()
    if gui or destroyed then
        return
    end
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not playerGui then
        return
    end
    local screen = Instance.new("ScreenGui")
    screen.Name = "LasQuintillizasAimbotsFOV"
    screen.IgnoreGuiInset = true
    screen.ResetOnSpawn = false
    screen.DisplayOrder = 1000
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    pcall(function()
        screen.ScreenInsets = Enum.ScreenInsets.None
        screen.ClipToDeviceSafeArea = false
    end)
    local ring = Instance.new("Frame")
    ring.Name = "Circle"
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.BackgroundTransparency = 1
    ring.BorderSizePixel = 0
    ring.Visible = false
    ring.Parent = screen
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0.5, 0)
    corner.Parent = ring
    local outline = Instance.new("UIStroke")
    outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    outline.Parent = ring
    if backgroundAsset then
        local image = Instance.new("ImageLabel")
        image.Name = "LasQuintillizasAimbots"
        image.AnchorPoint = Vector2.new(0, 1)
        image.Position = UDim2.new(0, 18, 1, -18)
        image.Size = UDim2.fromOffset(294, 191)
        image.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
        image.BorderSizePixel = 0
        image.Image = backgroundAsset
        image.ScaleType = Enum.ScaleType.Fit
        image.Visible = false
        image.Parent = screen
        local imageCorner = Instance.new("UICorner")
        imageCorner.CornerRadius = UDim.new(0, 10)
        imageCorner.Parent = image
        local title = Instance.new("TextLabel")
        title.Name = "Title"
        title.Size = UDim2.new(1, 0, 0, 28)
        title.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
        title.BackgroundTransparency = 0.2
        title.BorderSizePixel = 0
        title.Font = Enum.Font.GothamBold
        title.Text = "LasQuintillizasAimbots"
        title.TextColor3 = Color3.new(1, 1, 1)
        title.TextSize = 16
        title.Parent = image
        background = image
    end
    if UserInputService.TouchEnabled and CONFIG.TOUCH_CONTROLS then
        local function button(name, text, offset)
            local control = Instance.new("TextButton")
            control.Name = name
            control.AnchorPoint = Vector2.new(0.5, 0)
            control.Position = UDim2.new(0.5, offset, 0, 58)
            control.Size = UDim2.fromOffset(154, 44)
            control.BackgroundColor3 = Color3.fromRGB(34, 26, 44)
            control.BackgroundTransparency = 0.1
            control.BorderSizePixel = 0
            control.TextColor3 = Color3.new(1, 1, 1)
            control.Font = Enum.Font.GothamBold
            control.TextSize = 15
            control.Text = text
            control.ZIndex = 10
            control.Parent = screen
            local rounding = Instance.new("UICorner")
            rounding.CornerRadius = UDim.new(0, 12)
            rounding.Parent = control
            return control
        end
        toggleButton = button("ToggleAim", "Aimbot: OFF", 0)
        holdButton = button("HoldAim", "Mantener apuntado", 82)
        holdButton.Visible = false
        connections[#connections + 1] = toggleButton.Activated:Connect(function()
            if not destroyed then
                state.Enabled = not state.Enabled
            end
        end)
        connections[#connections + 1] = holdButton.InputBegan:Connect(function(input)
            if not destroyed and not holdInput
                and input.UserInputType == Enum.UserInputType.Touch then
                holdInput = input
                touchHolding = true
            end
        end)
        connections[#connections + 1] = holdButton.InputEnded:Connect(function(input)
            if input == holdInput then
                holdInput = nil
                touchHolding = false
            end
        end)
    end
    screen.Parent = playerGui
    gui, frame, stroke = screen, ring, outline
end

local function createDrawing()
    local ok, result = pcall(function()
        return Drawing.new("Circle")
    end)
    if not ok or not result then
        return false
    end
    circle = result
    local initialized = pcall(function()
        circle.Visible = false
        circle.Filled = false
        circle.NumSides = 96
        circle.ZIndex = 1000
    end)
    if not initialized then
        removeDrawing()
        return false
    end
    return true
end

local function updateCircle(center, visible, radius)
    createGui()
    if toggleButton and holdButton then
        local isHold = CONFIG.AIM_MODE == "Hold"
        local text = state.Enabled and "Aimbot: ON" or "Aimbot: OFF"
        if toggleButton.Text ~= text then
            toggleButton.Text = text
        end
        toggleButton.Position = UDim2.new(0.5, isHold and -82 or 0, 0, 58)
        holdButton.Visible = isHold and state.Enabled == true
        if not holdButton.Visible then
            touchHolding = false
            holdInput = nil
        end
    end
    if background then
        background.Visible = visible
    end
    if circle and frame then
        frame.Visible = false
    end
    local color = typeof(CONFIG.FOV_COLOR) == "Color3"
        and CONFIG.FOV_COLOR or Color3.new(1, 1, 1)
    local thickness = numberOr(CONFIG.FOV_THICKNESS, 2, 1, 20)
    local opacity = numberOr(CONFIG.FOV_TRANSPARENCY, 0.85, 0, 1)
    local filled = CONFIG.FOV_FILLED == true
    if circle then
        local ok = pcall(function()
            circle.Position = center
            circle.Radius = radius
            circle.Color = color
            circle.Thickness = thickness
            circle.Transparency = opacity
            circle.Filled = filled
            circle.Visible = visible
        end)
        if ok then
            return
        end
        removeDrawing()
    end
    createGui()
    if frame and stroke then
        frame.Position = UDim2.fromOffset(center.X, center.Y)
        frame.Size = UDim2.fromOffset(radius * 2, radius * 2)
        frame.BackgroundColor3 = color
        frame.BackgroundTransparency = filled and (1 - opacity) or 1
        frame.Visible = visible
        stroke.Color = color
        stroke.Thickness = thickness
        stroke.Transparency = 1 - opacity
    end
end

local function aliveCharacter(player)
    local character = player.Character
    if not character or not character:IsDescendantOf(Workspace) then
        return nil
    end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0
        or not root or not root:IsA("BasePart") then
        return nil
    end
    return character, humanoid, root
end

local function sameTeam(player)
    if player.Team and LocalPlayer.Team then
        return player.Team == LocalPlayer.Team
    end
    if player.Neutral or LocalPlayer.Neutral then
        return false
    end
    return player.TeamColor == LocalPlayer.TeamColor
end

local function targetPart(character)
    local name = type(CONFIG.AIM_PART) == "string" and CONFIG.AIM_PART or "Head"
    local part = character:FindFirstChild(name)
    if part and part:IsA("BasePart") then
        return part
    end
    local root = character:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        return root
    end
    return nil
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function clearLine(origin, destination, localCharacter, character)
    local direction = destination - origin
    if direction.Magnitude < 0.001 then
        return true
    end
    local ignored = { localCharacter, character }
    for _ = 1, 24 do
        rayParams.FilterDescendantsInstances = ignored
        local hit = Workspace:Raycast(origin, direction, rayParams)
        if not hit then
            return true
        end
        local instance = hit.Instance
        if not instance:IsA("BasePart") then
            return false
        end
        local transparency = 1 - (1 - instance.Transparency)
            * (1 - instance.LocalTransparencyModifier)
        if transparency < 0.95 then
            return false
        end
        ignored[#ignored + 1] = instance
    end
    return false
end

local function selectTarget(camera, center, radius, localCharacter, localRoot)
    local bestPart, bestPoint
    local bestScore = math.huge
    local maxDistance = numberOr(CONFIG.MAX_DISTANCE, 500, 0, 1000000)
    local predictionFactor = numberOr(CONFIG.PREDICTION_FACTOR, 0.12, 0, 5)
    local cameraPosition = camera.CFrame.Position
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then
            continue
        end
        if CONFIG.TEAM_CHECK and sameTeam(player) then
            continue
        end
        local character, _, root = aliveCharacter(player)
        if not character then
            continue
        end
        local part = targetPart(character)
        if not part then
            continue
        end
        local distance = (root.Position - localRoot.Position).Magnitude
        if distance > maxDistance then
            continue
        end
        local position = part.Position
        local projected, onScreen = camera:WorldToViewportPoint(position)
        if not onScreen or projected.Z <= 0 then
            continue
        end
        local screenDistance = (Vector2.new(projected.X, projected.Y) - center).Magnitude
        if screenDistance > radius then
            continue
        end
        local score = CONFIG.TARGET_MODE == "Distance" and distance or screenDistance
        if score >= bestScore then
            continue
        end
        local aimPoint = position
        if CONFIG.PREDICTION then
            aimPoint += part.AssemblyLinearVelocity * predictionFactor
        end
        if CONFIG.WALL_CHECK then
            if not clearLine(cameraPosition, position, localCharacter, character) then
                continue
            end
            if CONFIG.PREDICTION
                and not clearLine(cameraPosition, aimPoint, localCharacter, character) then
                continue
            end
        end
        bestScore, bestPart, bestPoint = score, part, aimPoint
    end
    return bestPart, bestPoint
end

function state.Destroy()
    if destroyed then
        return
    end
    destroyed = true
    state.Enabled = false
    state.Active = false
    holding = false
    touchHolding = false
    holdInput = nil
    for _, connection in ipairs(connections) do
        connection:Disconnect()
    end
    table.clear(connections)
    removeDrawing()
    if gui then
        gui:Destroy()
        gui, frame, stroke, background = nil, nil, nil, nil
        toggleButton, holdButton = nil, nil
    end
    if environment.LasQuintillizasAimbots == state then
        environment.LasQuintillizasAimbots = nil
    end
end

environment.LasQuintillizasAimbots = state
if UserInputService.TouchEnabled or not createDrawing() then
    createGui()
end

connections[#connections + 1] = UserInputService.InputBegan:Connect(function(input, processed)
    if destroyed or processed or UserInputService:GetFocusedTextBox() then
        return
    end
    if input.KeyCode == CONFIG.ENABLED_KEY then
        state.Enabled = not state.Enabled
    end
    if input.KeyCode == CONFIG.HOLD_KEY then
        holding = true
    end
end)

connections[#connections + 1] = UserInputService.InputEnded:Connect(function(input, processed)
    if input == holdInput then
        holdInput = nil
        touchHolding = false
    end
    if input.KeyCode == CONFIG.HOLD_KEY then
        holding = false
    end
    if destroyed or processed then
        return
    end
end)

connections[#connections + 1] = UserInputService.WindowFocusReleased:Connect(function()
    holding = false
    touchHolding = false
    holdInput = nil
end)

local function render()
    local camera = Workspace.CurrentCamera
    local active = state.Enabled == true
        and (CONFIG.AIM_MODE ~= "Hold" or holding or touchHolding)
        and UserInputService:GetFocusedTextBox() == nil
    if not camera then
        state.Active = false
        updateCircle(Vector2.zero, false, 0)
        return
    end
    local center = camera.ViewportSize / 2
    local radius = numberOr(CONFIG.FOV_RADIUS, 120, 0, 10000)
    state.Active = active
    updateCircle(center, active, radius)
    if not active then
        return
    end
    local localCharacter, _, localRoot = aliveCharacter(LocalPlayer)
    if not localCharacter then
        return
    end
    local part, point = selectTarget(camera, center, radius, localCharacter, localRoot)
    if not part or not part:IsDescendantOf(Workspace) or not point then
        return
    end
    local current = camera.CFrame
    if (point - current.Position).Magnitude < 0.001 then
        return
    end
    local smoothness = numberOr(CONFIG.SMOOTHNESS, 0.25, 0.05, 1)
    camera.CFrame = current:Lerp(CFrame.lookAt(current.Position, point), smoothness)
end

connections[#connections + 1] = RunService.RenderStepped:Connect(function()
    if destroyed then
        return
    end
    local ok, message = pcall(render)
    if not ok then
        state.Active = false
        pcall(function()
            if circle then
                circle.Visible = false
            end
            if frame then
                frame.Visible = false
            end
            if background then
                background.Visible = false
            end
        end)
        if os.clock() - lastWarning >= 5 then
            lastWarning = os.clock()
            warn("[LasQuintillizasAimbots] " .. tostring(message))
        end
    end
end)
