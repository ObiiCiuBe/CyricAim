
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Camera = Workspace.CurrentCamera
local LP = Players.LocalPlayer
local Mouse = LP:GetMouse()

--// CONFIG (Cấu hình sức mạnh tại đây)
getgenv().Config = {
    Aimbot = true,
    Hitbox = true,
    Tracers = true,          -- Lằng đỏ
    ShowFOV = true,          -- Vẽ vòng tròn FOV
    
    -- Sức mạnh Aim & Hit (Đã tăng 70%)
    AimFOV = 600,            -- Tăng từ 350 lên 600 (Quét rộng hơn)
    Prediction = 0.155,      -- Dự đoán di chuyển chuẩn hơn
    HitboxSize = 12,         -- Tăng từ 7 lên 12 (Dễ trúng hơn)
    HitboxTransparency = 0.7,
    
    -- Cài đặt khác
    AimKey = Enum.UserInputType.MouseButton2, -- Giữ Chuột Phải để Aim
    TeamCheck = true,        -- Bỏ qua đồng đội
    TargetPart = "HumanoidRootPart" -- Phần cơ thể để nhắm
}

--// DRAWING OBJECTS
local FOVCircle = Drawing.new("Circle")
FOVCircle.Color = Color3.fromRGB(255, 255, 255)
FOVCircle.Thickness = 1
FOVCircle.NumSides = 60
FOVCircle.Radius = getgenv().Config.AimFOV
FOVCircle.Filled = false
FOVCircle.Visible = false

local Arrows = {}
local Tracers = {}

--// UTILS
local function IsAlive(plr)
    return plr and plr.Character and plr.Character:FindFirstChild("Humanoid") and plr.Character.Humanoid.Health > 0
end

local function IsTeamMate(plr)
    if getgenv().Config.TeamCheck and plr.Team and LP.Team then
        return plr.Team == LP.Team
    end
    return false
end

local function GetRoot(char)
    return char:FindFirstChild(getgenv().Config.TargetPart) or char:FindFirstChild("HumanoidRootPart")
end

local function CreateDrawing(type)
    local obj = Drawing.new(type)
    obj.Visible = false
    if type == "Triangle" then
        obj.Filled = true
        obj.Color = Color3.fromRGB(255, 0, 0)
    elseif type == "Line" then
        obj.Color = Color3.fromRGB(255, 0, 0)
        obj.Thickness = 1.5
        obj.Transparency = 1
    end
    return obj
end

--// AIMBOT LOGIC
local function GetClosestTarget()
    local closest, shortestDistance = nil, getgenv().Config.AimFOV
    
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= LP and IsAlive(plr) and not IsTeamMate(plr) then
            local root = GetRoot(plr.Character)
            if root then
                local pos, onscreen = Camera:WorldToViewportPoint(root.Position)
                
                if onscreen then
                    local distance = (Vector2.new(pos.X, pos.Y) - Vector2.new(Mouse.X, Mouse.Y)).Magnitude
                    
                    if distance < shortestDistance then
                        shortestDistance = distance
                        closest = plr
                    end
                end
            end
        end
    end
    return closest
end

--// MAIN LOOP
RunService.RenderStepped:Connect(function()
    -- Cập nhật FOV Circle
    FOVCircle.Position = Vector2.new(Mouse.X, Mouse.Y + 36) -- Chỉnh lại chút cho chuẩn tâm chuột
    FOVCircle.Radius = getgenv().Config.AimFOV
    FOVCircle.Visible = getgenv().Config.ShowFOV

    local aimTarget = nil
    if UserInputService:IsMouseButtonPressed(getgenv().Config.AimKey) then
        aimTarget = GetClosestTarget()
    end

    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= LP then
            -- 1. Xử lý Drawing (Visuals)
            if not Arrows[plr] then Arrows[plr] = CreateDrawing("Triangle") end
            if not Tracers[plr] then Tracers[plr] = CreateDrawing("Line") end

            if IsAlive(plr) and not IsTeamMate(plr) then
                local root = GetRoot(plr.Character)
                if root then
                    -- HITBOX EXPANSION (Áp dụng cho TOÀN BỘ kẻ địch)
                    if getgenv().Config.Hitbox then
                        root.Size = Vector3.new(getgenv().Config.HitboxSize, getgenv().Config.HitboxSize, getgenv().Config.HitboxSize)
                        root.Transparency = getgenv().Config.HitboxTransparency
                        root.BrickColor = BrickColor.new("Really red")
                        root.CanCollide = false
                    end

                    -- VISUALS CALCULATION
                    local pos, onscreen = Camera:WorldToViewportPoint(root.Position)

                    -- Mũi tên (Offscreen)
                    if not onscreen then
                        local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                        local dir = (Vector2.new(pos.X, pos.Y) - center).Unit
                        local arrowPos = center + dir * 300 -- Khoảng cách mũi tên
                        Arrows[plr].PointA = arrowPos
                        Arrows[plr].PointB = arrowPos + Vector2.new(-10, 20)
                        Arrows[plr].PointC = arrowPos + Vector2.new(10, 20)
                        Arrows[plr].Visible = true
                    else
                        Arrows[plr].Visible = false
                    end

                    -- Lằng đỏ (Tracers)
                    if onscreen and getgenv().Config.Tracers then
                        Tracers[plr].From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                        Tracers[plr].To = Vector2.new(pos.X, pos.Y)
                        Tracers[plr].Visible = true
                    else
                        Tracers[plr].Visible = false
                    end
                end
            else
                -- Ẩn nếu chết hoặc là đồng đội
                Arrows[plr].Visible = false
                Tracers[plr].Visible = false
            end
        end
    end

    -- AIMBOT EXECUTION
    if aimTarget and getgenv().Config.Aimbot then
        local root = GetRoot(aimTarget.Character)
        if root then
            local predictedPos = root.Position + (root.Velocity * getgenv().Config.Prediction)
            Camera.CFrame = CFrame.new(Camera.CFrame.Position, predictedPos)
        end
    end
end)

-- Dọn dẹp khi người chơi thoát
Players.PlayerRemoving:Connect(function(plr)
    if Arrows[plr] then Arrows[plr]:Remove() Arrows[plr] = nil end
    if Tracers[plr] then Tracers[plr]:Remove() Tracers[plr] = nil end
end)
