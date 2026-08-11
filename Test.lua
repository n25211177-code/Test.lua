--[[
    ОЧЕНЬ СИЛЬНЫЕ КОЛЛИЗИИ | DELTA EXECUTOR
    Активируй, подойди к игроку = он улетит
]]

local Players = game:GetPlayers
local LocalPlayer = game.Players.LocalPlayer
local RunService = game:GetService("RunService")

-- Настройки
local RADIUS = 20          -- Радиус срабатывания в studs
local FORCE = 500000       -- Сила отбрасывания
local VERTICAL = 3000      -- Вертикальная составляющая
local CHECK_DELAY = 0.05   -- Задержка между проверками (сек)

-- Состояние
local enabled = false
local connection = nil

-- GUI библиотека (самодельный Drawing UI)
local DrawingLib = loadstring(game:HttpGet("https://raw.githubusercontent.com/NTDCore/Drawing-Library/main/DrawingLib.lua"))()
if not DrawingLib then
    -- Запасной вариант через CoreGui
    warn("Drawing Library не загрузилась, используем встроенный UI")
end

-- Создание GUI
local function createGUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "CollisionMenu"
    gui.ResetOnSpawn = false
    gui.Parent = game.CoreGui

    -- Главная кнопка
    local mainBtn = Instance.new("TextButton")
    mainBtn.Name = "MainButton"
    mainBtn.Size = UDim2.new(0, 50, 0, 50)
    mainBtn.Position = UDim2.new(0.5, -25, 0.8, 0)
    mainBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    mainBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    mainBtn.Text = "⚡"
    mainBtn.TextScaled = true
    mainBtn.BorderSizePixel = 0
    mainBtn.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = mainBtn

    -- Меню
    local menuFrame = Instance.new("Frame")
    menuFrame.Name = "MenuFrame"
    menuFrame.Size = UDim2.new(0, 200, 0, 150)
    menuFrame.Position = UDim2.new(0.5, -100, 0.6, 0)
    menuFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    menuFrame.BorderSizePixel = 0
    menuFrame.Visible = false
    menuFrame.Parent = gui

    local menuCorner = Instance.new("UICorner")
    menuCorner.CornerRadius = UDim.new(0, 10)
    menuCorner.Parent = menuFrame

    -- Заголовок
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 30)
    title.Position = UDim2.new(0, 0, 0, 10)
    title.BackgroundTransparency = 1
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Text = "МЕНЮ КОЛЛИЗИЙ"
    title.TextScaled = true
    title.Font = Enum.Font.GothamBold
    title.Parent = menuFrame

    -- Кнопка "Очень сильные коллизии"
    local collisionBtn = Instance.new("TextButton")
    collisionBtn.Name = "CollisionButton"
    collisionBtn.Size = UDim2.new(0.8, 0, 0, 40)
    collisionBtn.Position = UDim2.new(0.1, 0, 0.35, 0)
    collisionBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    collisionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    collisionBtn.Text = "очень сильные коллизии"
    collisionBtn.TextScaled = true
    collisionBtn.Font = Enum.Font.GothamBold
    collisionBtn.BorderSizePixel = 0
    collisionBtn.Parent = menuFrame

    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 8)
    btnCorner.Parent = collisionBtn

    -- Статус
    local statusLabel = Instance.new("TextLabel")
    statusLabel.Name = "StatusLabel"
    statusLabel.Size = UDim2.new(1, 0, 0, 20)
    statusLabel.Position = UDim2.new(0, 0, 0.75, 0)
    statusLabel.BackgroundTransparency = 1
    statusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
    statusLabel.Text = "Статус: ВЫКЛ"
    statusLabel.TextScaled = true
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.Parent = menuFrame

    -- Логика кнопок
    mainBtn.MouseButton1Click:Connect(function()
        menuFrame.Visible = not menuFrame.Visible
    end)

    collisionBtn.MouseButton1Click:Connect(function()
        enabled = not enabled
        menuFrame.Visible = false

        if enabled then
            collisionBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
            statusLabel.Text = "Статус: ВКЛ"
            statusLabel.TextColor3 = Color3.fromRGB(50, 200, 50)
        else
            collisionBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
            statusLabel.Text = "Статус: ВЫКЛ"
            statusLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
        end
    end)

    return gui
end

-- Функция отбрасывания игрока
local function yeetPlayer(targetPlayer)
    local character = targetPlayer.Character
    if not character then return end

    local hrp = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChild("Humanoid")
    if not hrp or not humanoid then return end

    -- Случайное направление с вертикальным компонентом
    local randomDir = Vector3.new(
        math.random(-100, 100) / 100,
        1,
        math.random(-100, 100) / 100
    ).Unit

    local velocity = randomDir * FORCE + Vector3.new(0, VERTICAL, 0)

    -- Применяем скорость
    hrp.Velocity = velocity

    -- Дополнительный буст через BodyVelocity
    local bv = Instance.new("BodyVelocity")
    bv.Name = "YeetForce"
    bv.MaxForce = Vector3.new(FORCE * 2, FORCE * 2, FORCE * 2)
    bv.Velocity = velocity
    bv.Parent = hrp

    -- Убираем BodyVelocity через 0.5 сек
    task.delay(0.5, function()
        if bv then
            bv:Destroy()
        end
    end)

    -- Временно вырубаем анимации для лучшего эффекта
    humanoid.PlatformStand = true
    task.delay(0.3, function()
        if humanoid then
            humanoid.PlatformStand = false
        end
    end)
end

-- Основной цикл проверки
local function startCollisionLoop()
    if connection then connection:Disconnect() end

    connection = RunService.Heartbeat:Connect(function()
        if not enabled then return end

        local myChar = LocalPlayer.Character
        if not myChar then return end

        local myHRP = myChar:FindFirstChild("HumanoidRootPart")
        if not myHRP then return end

        for _, player in ipairs(Players()) do
            if player == LocalPlayer then continue end

            local targetChar = player.Character
            if not targetChar then continue end

            local targetHRP = targetChar:FindFirstChild("HumanoidRootPart")
            if not targetHRP then continue end

            -- Проверка дистанции
            local distance = (targetHRP.Position - myHRP.Position).Magnitude
            if distance <= RADIUS then
                yeetPlayer(player)
            end
        end
    end)
end

-- Инициализация
createGUI()
startCollisionLoop()

print("СКРИПТ ЗАГРУЖЕН | Активируй кнопку в меню")
