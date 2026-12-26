local LibraryURL = "https://raw.githubusercontent.com/kaieyeto/nameless-cheats/refs/heads/main/NamelessEnhancements-library.lua"

local Success, Error = pcall(function()
    loadstring(game:HttpGet(LibraryURL))()
end)

if not Success then
    warn("library error: " .. tostring(Error))
    return
end

local Library = getgenv().Library
if not Library then
    warn("library failed to load")
    return
end

local Services = getgenv().Services
local function Svc(name)
    if Services and Services[name] then return Services[name] end
    return game:GetService(name)
end

local Players = Svc("Players")
local RunService = Svc("RunService")
local UserInputService = Svc("UserInputService")
local VirtualUser = Svc("VirtualUser")
local Lighting = Svc("Lighting")
local TeleportService = Svc("TeleportService")
local Workspace = Svc("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local function SetTheme()
    local Colors = {
        Accent = Color3.fromRGB(255, 255, 255),
        Background = Color3.fromRGB(9, 9, 9),
        SectionBackground = Color3.fromRGB(17, 17, 17),
        OtherBackgrounds = Color3.fromRGB(27, 27, 27),
        LowContrast = Color3.fromRGB(22, 22, 22),
        Outline = Color3.fromRGB(42, 42, 42),
        HighContrast = Color3.fromRGB(75, 75, 75),
        Inactive = Color3.fromRGB(105, 105, 105),
        Unselected = Color3.fromRGB(155, 155, 155),
        Placeholder = Color3.fromRGB(125, 125, 125),
        TextColor = Color3.fromRGB(255, 255, 255),
        Warning = Color3.fromRGB(190, 190, 190),
        Danger = Color3.fromRGB(130, 130, 130)
    }

    for Name, Color in pairs(Colors) do
        pcall(function() Library:Refresh(Name, Color) end)
    end
end

SetTheme()

local function GetCharacter()
    return LocalPlayer.Character
end

local function GetRoot(character)
    character = character or GetCharacter()
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function GetHumanoid(character)
    character = character or GetCharacter()
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function Notify(Title, Description)
    Library:Notify({
        Title = Title,
        Description = Description,
        Duration = 3
    })
end

local State = {
    WalkSpeed = 16,
    JumpPower = 50,
    SpeedEnabled = false,
    Fly = false,
    FlySpeed = 60,
    FlyMode = "Camera",
    Noclip = false,
    InfJump = false,
    AntiAFK = false,
    Fullbright = false,
    ESP = false,
    ESPBoxes = true,
    ESPNames = true,
    ESPHealth = true,
    ESPDistance = false,
    ESPTeamCheck = false,
    ESPMaxDistance = 1500,
    ESPColor = Color3.fromRGB(255, 255, 255),
    PlayerTPPosition = "Beside",
    _flyConnection = nil,
    _flyVelocity = nil,
    _flyGyro = nil,
    _noclipConnection = nil,
    _jumpConnection = nil,
    _afkConnection = nil,
    _espConnection = nil,
    _espPlayers = {},
    _savedCollisions = {},
}

local OriginalLighting = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    FogEnd = Lighting.FogEnd,
    GlobalShadows = Lighting.GlobalShadows,
}

local function ApplyWalkSpeed()
    local humanoid = GetHumanoid()
    if humanoid then
        humanoid.WalkSpeed = State.SpeedEnabled and State.WalkSpeed or 16
    end
end

local function ApplyJumpPower()
    local humanoid = GetHumanoid()
    if humanoid then
        pcall(function() humanoid.UseJumpPower = true end)
        humanoid.JumpPower = State.JumpPower
    end
end

local function StopFly()
    if State._flyConnection then
        State._flyConnection:Disconnect()
        State._flyConnection = nil
    end
    if State._flyVelocity then
        State._flyVelocity:Destroy()
        State._flyVelocity = nil
    end
    if State._flyGyro then
        State._flyGyro:Destroy()
        State._flyGyro = nil
    end
end

local function StartFly()
    StopFly()
    local root = GetRoot()
    if not root then
        Notify("Fly", "Character not ready")
        return
    end

    local gyro = Instance.new("BodyGyro")
    gyro.P = 90000
    gyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    gyro.CFrame = root.CFrame
    gyro.Parent = root

    local velocity = Instance.new("BodyVelocity")
    velocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    velocity.Velocity = Vector3.zero
    velocity.Parent = root

    State._flyGyro = gyro
    State._flyVelocity = velocity

    State._flyConnection = RunService.Heartbeat:Connect(function()
        local currentRoot = GetRoot()
        if not currentRoot or not velocity.Parent or not gyro.Parent then
            StopFly()
            return
        end

        local cameraFrame = Workspace.CurrentCamera.CFrame
        local forward = State.FlyMode == "Camera" and cameraFrame.LookVector or currentRoot.CFrame.LookVector
        local right = State.FlyMode == "Camera" and cameraFrame.RightVector or currentRoot.CFrame.RightVector
        local direction = Vector3.zero

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then direction += forward end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then direction -= forward end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then direction += right end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then direction -= right end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.yAxis end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then direction -= Vector3.yAxis end

        velocity.Velocity = direction.Magnitude > 0 and direction.Unit * State.FlySpeed or Vector3.zero
        gyro.CFrame = cameraFrame
    end)
end

local function SetFly(enabled)
    State.Fly = enabled
    if enabled then StartFly() else StopFly() end
end

local function RestoreCollisions()
    for part, canCollide in pairs(State._savedCollisions) do
        if part and part.Parent then
            pcall(function() part.CanCollide = canCollide end)
        end
    end
    table.clear(State._savedCollisions)
end

local function StopNoclip()
    if State._noclipConnection then
        State._noclipConnection:Disconnect()
        State._noclipConnection = nil
    end
    RestoreCollisions()
end

local function StartNoclip()
    if State._noclipConnection then return end
    State._noclipConnection = RunService.Stepped:Connect(function()
        local character = GetCharacter()
        if not character then return end
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                if State._savedCollisions[part] == nil then
                    State._savedCollisions[part] = part.CanCollide
                end
                part.CanCollide = false
            end
        end
    end)
end

local function SetNoclip(enabled)
    State.Noclip = enabled
    if enabled then StartNoclip() else StopNoclip() end
end

local function SetInfiniteJump(enabled)
    State.InfJump = enabled
    if State._jumpConnection then
        State._jumpConnection:Disconnect()
        State._jumpConnection = nil
    end
    if enabled then
        State._jumpConnection = UserInputService.JumpRequest:Connect(function()
            local humanoid = GetHumanoid()
            if humanoid then
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end)
    end
end

local function SetAntiAFK(enabled)
    State.AntiAFK = enabled
    if State._afkConnection then
        State._afkConnection:Disconnect()
        State._afkConnection = nil
    end
    if enabled then
        State._afkConnection = LocalPlayer.Idled:Connect(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.zero)
        end)
    end
end

local function SetFullbright(enabled)
    State.Fullbright = enabled
    if enabled then
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
        Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        Lighting.Brightness = 3
        Lighting.ClockTime = 14
        Lighting.FogEnd = 1000000
        Lighting.GlobalShadows = false
    else
        for property, value in pairs(OriginalLighting) do
            pcall(function() Lighting[property] = value end)
        end
    end
end

local function RemoveESPFor(player)
    local drawings = State._espPlayers[player]
    if not drawings then return end
    for _, drawing in pairs(drawings) do
        pcall(function() drawing:Remove() end)
    end
    State._espPlayers[player] = nil
end

local function MakeDrawing(kind)
    local drawing = Drawing.new(kind)
    drawing.Visible = false
    return drawing
end

local function AddESPFor(player)
    if player == LocalPlayer or State._espPlayers[player] then return end

    local drawings = {
        box = MakeDrawing("Square"),
        name = MakeDrawing("Text"),
        health = MakeDrawing("Square"),
        distance = MakeDrawing("Text"),
    }

    drawings.box.Thickness = 1
    drawings.box.Filled = false
    drawings.box.Color = State.ESPColor

    drawings.name.Size = 14
    drawings.name.Center = true
    drawings.name.Outline = true
    drawings.name.Color = Color3.new(1, 1, 1)

    drawings.health.Thickness = 1
    drawings.health.Filled = true

    drawings.distance.Size = 12
    drawings.distance.Center = true
    drawings.distance.Outline = true
    drawings.distance.Color = Color3.new(1, 1, 1)

    State._espPlayers[player] = drawings
end

local function HideESP(drawings)
    for _, drawing in pairs(drawings) do
        drawing.Visible = false
    end
end

local function RenderESP()
    local camera = Workspace.CurrentCamera
    if not camera then return end

    local localRoot = GetRoot()
    for player, drawings in pairs(State._espPlayers) do
        local character = player.Character
        local root = GetRoot(character)
        local humanoid = GetHumanoid(character)
        local head = character and character:FindFirstChild("Head")

        if not player.Parent or not root or not humanoid or not head or humanoid.Health <= 0 then
            HideESP(drawings)
            continue
        end

        if State.ESPTeamCheck and LocalPlayer.Team and player.Team == LocalPlayer.Team then
            HideESP(drawings)
            continue
        end

        local distance = localRoot and (localRoot.Position - root.Position).Magnitude or 0
        if distance > State.ESPMaxDistance then
            HideESP(drawings)
            continue
        end

        local rootPosition, onScreen = camera:WorldToViewportPoint(root.Position)
        local headPosition = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
        local feetPosition = camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
        if not onScreen or headPosition.Z <= 0 or feetPosition.Z <= 0 then
            HideESP(drawings)
            continue
        end

        local height = math.abs(headPosition.Y - feetPosition.Y)
        local width = height * 0.55
        local top = headPosition.Y
        local left = rootPosition.X - width / 2
        local healthRatio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)

        drawings.box.Color = State.ESPColor
        drawings.box.Size = Vector2.new(width, height)
        drawings.box.Position = Vector2.new(left, top)
        drawings.box.Visible = State.ESPBoxes

        drawings.name.Text = player.Name
        drawings.name.Position = Vector2.new(rootPosition.X, top - 18)
        drawings.name.Visible = State.ESPNames

        drawings.health.Size = Vector2.new(3, height * healthRatio)
        drawings.health.Position = Vector2.new(left - 6, top + height * (1 - healthRatio))
        drawings.health.Color = Color3.fromRGB(255, 255, 255)
        drawings.health.Visible = State.ESPHealth

        drawings.distance.Text = string.format("%dm", math.floor(distance))
        drawings.distance.Position = Vector2.new(rootPosition.X, feetPosition.Y + 3)
        drawings.distance.Visible = State.ESPDistance
    end
end

local function StopESP()
    if State._espConnection then
        State._espConnection:Disconnect()
        State._espConnection = nil
    end
    for player in pairs(State._espPlayers) do
        RemoveESPFor(player)
    end
end

local function StartESP()
    StopESP()
    for _, player in ipairs(Players:GetPlayers()) do
        AddESPFor(player)
    end
    State._espConnection = RunService.RenderStepped:Connect(RenderESP)
end

local function SetESP(enabled)
    State.ESP = enabled
    if enabled then StartESP() else StopESP() end
end

local function GetPlayerNames()
    local names = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            table.insert(names, player.Name)
        end
    end
    table.sort(names)
    return names
end

local function GetPlayerFromName(name)
    if not name or name == "None" then return nil end
    return Players:FindFirstChild(name)
end

Library.BrandLogoStyle = "Beta"

local Window = Library:Window({
    BrandName = "Solix Hub",
    Game = "Utility",
    Size = UDim2.fromOffset(870, 626),
    MenuKey = Enum.KeyCode.RightControl
})

local PlayerTab = Window:AddTab({ Title = "Player" })
local TeleportTab = Window:AddTab({ Title = "Teleport" })
local VisualTab = Window:AddTab({ Title = "Visuals" })
local MiscTab = Window:AddTab({ Title = "Misc" })

local MovementSection = PlayerTab:AddSection({ Title = "Movement", Side = 1 })
local MovementOptions = PlayerTab:AddSection({ Title = "Movement Options", Side = 1 })
local PlayerListSection = PlayerTab:AddSection({ Title = "Players", Side = 2 })
local CharacterSection = PlayerTab:AddSection({ Title = "Character", Side = 2 })

MovementSection:AddToggle({
    Text = "Speed Changer",
    Flag = "SpeedEnabled",
    Default = false,
    Callback = function(Value)
        State.SpeedEnabled = Value
        ApplyWalkSpeed()
    end
})

MovementSection:AddSlider({
    Text = "Walk Speed",
    Flag = "WalkSpeed",
    Min = 16, Max = 500, Default = 16,
    Callback = function(Value)
        State.WalkSpeed = Value
        ApplyWalkSpeed()
    end
})

MovementSection:AddDropdown({
    Text = "Speed Preset",
    Flag = "SpeedPreset",
    Options = { "Default", "Fast", "Very Fast" },
    Default = "Default",
    Callback = function(Value)
        local presets = { Default = 16, Fast = 32, ["Very Fast"] = 60 }
        if presets[Value] then
            State.WalkSpeed = presets[Value]
            ApplyWalkSpeed()
        end
    end
})

MovementSection:AddSlider({
    Text = "Jump Power",
    Flag = "JumpPower",
    Min = 50, Max = 500, Default = 50,
    Callback = function(Value)
        State.JumpPower = Value
        ApplyJumpPower()
    end
})

MovementSection:AddDropdown({
    Text = "Jump Preset",
    Flag = "JumpPreset",
    Options = { "Default", "High", "Very High" },
    Default = "Default",
    Callback = function(Value)
        local presets = { Default = 50, High = 85, ["Very High"] = 130 }
        if presets[Value] then
            State.JumpPower = presets[Value]
            ApplyJumpPower()
        end
    end
})

MovementSection:AddToggle({
    Text = "Fly",
    Flag = "FlyToggle",
    Default = false,
    Callback = SetFly
})

MovementSection:AddSlider({
    Text = "Fly Speed",
    Flag = "FlySpeed",
    Min = 20, Max = 500, Default = 60,
    Callback = function(Value) State.FlySpeed = Value end
})

MovementOptions:AddDropdown({
    Text = "Fly Direction",
    Flag = "FlyDirection",
    Options = { "Camera", "Character" },
    Default = "Camera",
    Callback = function(Value) State.FlyMode = Value end
})

MovementOptions:AddToggle({
    Text = "Noclip",
    Flag = "NoclipToggle",
    Default = false,
    Callback = SetNoclip
})

MovementOptions:AddToggle({
    Text = "Infinite Jump",
    Flag = "InfJump",
    Default = false,
    Callback = SetInfiniteJump
})

local SelectedPlayer = nil

PlayerListSection:AddDropdown({
    Text = "Select Player",
    Flag = "SelectedPlayer",
    Options = GetPlayerNames(),
    Search = true,
    Callback = function(Value)
        SelectedPlayer = Value
    end
})

PlayerListSection:AddButton({
    Text = "Refresh Player List",
    Callback = function()
        local names = GetPlayerNames()
        if #names == 0 then names = { "None" } end
        PlayerListSection:AddDropdown({
            Text = "Updated Player List",
            Flag = "PlayerRefresh_" .. tostring(os.clock()),
            Options = names,
            Search = true,
            Callback = function(Value) SelectedPlayer = Value end
        })
        Notify("Players", string.format("Found %d players", #names))
    end
})

PlayerListSection:AddDropdown({
    Text = "Teleport Position",
    Flag = "PlayerTPPosition",
    Options = { "Beside", "Behind", "Above" },
    Default = "Beside",
    Callback = function(Value) State.PlayerTPPosition = Value end
})

PlayerListSection:AddButton({
    Text = "Teleport To Player",
    Callback = function()
        local target = GetPlayerFromName(SelectedPlayer)
        local targetRoot = target and GetRoot(target.Character)
        local root = GetRoot()
        if not root or not targetRoot then
            Notify("Teleport", "Select a spawned player")
            return
        end
        local offset = Vector3.new(3, 0, 0)
        if State.PlayerTPPosition == "Behind" then
            offset = -targetRoot.CFrame.LookVector * 3
        elseif State.PlayerTPPosition == "Above" then
            offset = Vector3.new(0, 6, 0)
        end
        root.CFrame = targetRoot.CFrame + offset
        Notify("Teleport", "Moved to " .. target.Name)
    end
})

CharacterSection:AddButton({
    Text = "Respawn Character",
    Callback = function()
        local humanoid = GetHumanoid()
        if humanoid then humanoid.Health = 0 end
    end
})

CharacterSection:AddButton({
    Text = "Full Heal",
    Callback = function()
        local humanoid = GetHumanoid()
        if humanoid then
            humanoid.Health = humanoid.MaxHealth
            Notify("Character", "Health restored")
        end
    end
})

local CoordinateSection = TeleportTab:AddSection({ Title = "Coordinates", Side = 1 })
local WaypointSection = TeleportTab:AddSection({ Title = "Waypoints", Side = 2 })

local Coordinates = { X = 0, Y = 0, Z = 0 }

CoordinateSection:AddSlider({
    Text = "X", Flag = "CoordX", Min = -10000, Max = 10000, Default = 0,
    Callback = function(Value) Coordinates.X = Value end
})

CoordinateSection:AddSlider({
    Text = "Y", Flag = "CoordY", Min = -1000, Max = 10000, Default = 0,
    Callback = function(Value) Coordinates.Y = Value end
})

CoordinateSection:AddSlider({
    Text = "Z", Flag = "CoordZ", Min = -10000, Max = 10000, Default = 0,
    Callback = function(Value) Coordinates.Z = Value end
})

CoordinateSection:AddDropdown({
    Text = "Coordinate Preset",
    Flag = "CoordinatePreset",
    Options = { "Origin", "High Above Map", "Below Map" },
    Default = "Origin",
    Callback = function(Value)
        if Value == "Origin" then
            Coordinates.X, Coordinates.Y, Coordinates.Z = 0, 0, 0
        elseif Value == "High Above Map" then
            Coordinates.Y = 500
        elseif Value == "Below Map" then
            Coordinates.Y = -100
        end
    end
})

CoordinateSection:AddButton({
    Text = "Teleport To Coordinates",
    Callback = function()
        local root = GetRoot()
        if root then
            root.CFrame = CFrame.new(Coordinates.X, Coordinates.Y, Coordinates.Z)
            Notify("Teleport", string.format("Moved to %.0f, %.0f, %.0f", Coordinates.X, Coordinates.Y, Coordinates.Z))
        end
    end
})

local Waypoints = {}
local SelectedWaypoint = "None"

WaypointSection:AddDropdown({
    Text = "Saved Waypoint",
    Flag = "WaypointSelect",
    Options = { "None" },
    Default = "None",
    Callback = function(Value) SelectedWaypoint = Value end
})

WaypointSection:AddButton({
    Text = "Save Current Position",
    Callback = function()
        local root = GetRoot()
        if not root then
            Notify("Waypoint", "Character not ready")
            return
        end
        local index = 1
        while Waypoints["Waypoint " .. index] do index += 1 end
        local name = "Waypoint " .. index
        Waypoints[name] = root.CFrame
        local names = {}
        for n in pairs(Waypoints) do table.insert(names, n) end
        table.sort(names)
        WaypointSection:AddDropdown({
            Text = "Updated Waypoint List",
            Flag = "WaypointRefresh_" .. tostring(os.clock()),
            Options = names,
            Callback = function(Value) SelectedWaypoint = Value end
        })
        Notify("Waypoint", "Saved " .. name)
    end
})

WaypointSection:AddButton({
    Text = "Teleport To Waypoint",
    Callback = function()
        local root = GetRoot()
        if not root or not Waypoints[SelectedWaypoint] then
            Notify("Waypoint", "Choose a saved waypoint")
            return
        end
        root.CFrame = Waypoints[SelectedWaypoint]
        Notify("Waypoint", "Moved to " .. SelectedWaypoint)
    end
})

WaypointSection:AddButton({
    Text = "Delete Selected Waypoint",
    Callback = function()
        if not SelectedWaypoint or not Waypoints[SelectedWaypoint] then
            Notify("Waypoint", "Choose a waypoint to delete")
            return
        end
        local name = SelectedWaypoint
        Waypoints[name] = nil
        SelectedWaypoint = "None"
        local names = {}
        for n in pairs(Waypoints) do table.insert(names, n) end
        table.sort(names)
        WaypointSection:AddDropdown({
            Text = "Updated Waypoint List",
            Flag = "WaypointRefresh_" .. tostring(os.clock()),
            Options = #names > 0 and names or { "None" },
            Callback = function(Value) SelectedWaypoint = Value end
        })
        Notify("Waypoint", "Deleted " .. name)
    end
})

local WorldSection = VisualTab:AddSection({ Title = "World", Side = 1 })
local ESPSection = VisualTab:AddSection({ Title = "Player ESP", Side = 2 })
local ESPOptions = VisualTab:AddSection({ Title = "ESP Options", Side = 2 })

WorldSection:AddToggle({
    Text = "Fullbright",
    Flag = "Fullbright",
    Default = false,
    Callback = SetFullbright
})

WorldSection:AddDropdown({
    Text = "Lighting Preset",
    Flag = "LightingPreset",
    Options = { "Original", "Bright", "Night" },
    Default = "Original",
    Callback = function(Value)
        if Value == "Original" then
            SetFullbright(false)
        elseif Value == "Bright" then
            SetFullbright(true)
        elseif Value == "Night" then
            SetFullbright(false)
            Lighting.ClockTime = 0
            Lighting.Brightness = 0.5
        end
    end
})

ESPSection:AddToggle({
    Text = "Player ESP",
    Flag = "ESP",
    Default = false,
    Callback = SetESP
})

ESPSection:AddToggle({
    Text = "Boxes",
    Flag = "ESPBoxes",
    Default = true,
    Callback = function(Value) State.ESPBoxes = Value end
})

ESPSection:AddToggle({
    Text = "Names",
    Flag = "ESPNames",
    Default = true,
    Callback = function(Value) State.ESPNames = Value end
})

ESPSection:AddToggle({
    Text = "Health Bars",
    Flag = "ESPHealth",
    Default = true,
    Callback = function(Value) State.ESPHealth = Value end
})

ESPOptions:AddToggle({
    Text = "Distance",
    Flag = "ESPDistance",
    Default = false,
    Callback = function(Value) State.ESPDistance = Value end
})

ESPOptions:AddToggle({
    Text = "Team Check",
    Flag = "ESPTeamCheck",
    Default = false,
    Callback = function(Value) State.ESPTeamCheck = Value end
})

ESPOptions:AddSlider({
    Text = "Max Distance",
    Flag = "ESPMaxDistance",
    Min = 100, Max = 5000, Default = 1500,
    Callback = function(Value) State.ESPMaxDistance = Value end
})

ESPOptions:AddColorPicker({
    Text = "ESP Colour",
    Flag = "ESPColour",
    Default = Color3.fromRGB(255, 255, 255),
    Callback = function(Value) State.ESPColor = Value end
})

local UtilitySection = MiscTab:AddSection({ Title = "Utility", Side = 1 })
local ServerSection = MiscTab:AddSection({ Title = "Server", Side = 2 })

UtilitySection:AddToggle({
    Text = "Anti-AFK",
    Flag = "AntiAFK",
    Default = false,
    Callback = SetAntiAFK
})

ServerSection:AddButton({
    Text = "Rejoin Server",
    Callback = function()
        pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    end
})

ServerSection:AddButton({
    Text = "Copy Job ID",
    Callback = function()
        if setclipboard then
            setclipboard(tostring(game.JobId))
            Notify("Clipboard", "Job ID copied")
        else
            Notify("Clipboard", "Clipboard unavailable")
        end
    end
})

ServerSection:AddButton({
    Text = "Copy Server Link",
    Callback = function()
        if setclipboard then
            setclipboard(string.format("https://www.roblox.com/games/%s?gameInstanceId=%s", game.PlaceId, game.JobId))
            Notify("Clipboard", "Server link copied")
        end
    end
})

local DefaultFOV = Camera and Camera.FieldOfView or 70
local CameraSection = MiscTab:AddSection({ Title = "Camera", Side = 1 })

CameraSection:AddSlider({
    Text = "Field Of View",
    Flag = "FOV",
    Min = 30, Max = 120, Default = DefaultFOV,
    Callback = function(Value)
        local camera = Workspace.CurrentCamera
        if camera then camera.FieldOfView = Value end
    end
})

CameraSection:AddButton({
    Text = "Reset Field Of View",
    Callback = function()
        local camera = Workspace.CurrentCamera
        if camera then camera.FieldOfView = DefaultFOV end
    end
})

local function Cleanup()
    SetFly(false)
    SetNoclip(false)
    SetInfiniteJump(false)
    SetAntiAFK(false)
    SetESP(false)
    SetFullbright(false)
    State.SpeedEnabled = false
    ApplyWalkSpeed()
    State.JumpPower = 50
    ApplyJumpPower()
    local camera = Workspace.CurrentCamera
    if camera then camera.FieldOfView = DefaultFOV end
end

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.75)
    ApplyWalkSpeed()
    ApplyJumpPower()
    if State.Noclip then
        StopNoclip()
        StartNoclip()
    end
    if State.Fly then
        StartFly()
    end
end)

Players.PlayerAdded:Connect(function(player)
    if State.ESP then AddESPFor(player) end
end)

Players.PlayerRemoving:Connect(function(player)
    RemoveESPFor(player)
end)

ServerSection:AddButton({
    Text = "Unload Hub",
    Callback = function()
        Cleanup()
        if Library and Library.Unload then Library:Unload() end
    end
})

ApplyWalkSpeed()
ApplyJumpPower()
Window:InitPanels()
Notify("Solix Hub", "Loaded. RightControl toggles the UI.")
