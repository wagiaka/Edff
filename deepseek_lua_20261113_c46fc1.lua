local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local function getGuiParent()
	local ok, coreGui = pcall(function() return game:GetService("CoreGui") end)
	if ok and coreGui then
		local testOk = pcall(function()
			local f = Instance.new("Folder")
			f.Parent = coreGui
			f:Destroy()
		end)
		if testOk then return coreGui end
	end
	return player:WaitForChild("PlayerGui")
end

local guiParent = getGuiParent()

local CONFIG = {
	WalkSpeed = 40,
	JumpPower = 95,
	FlySpeed = 55,
	EquipInterval = 1.0,
	ChopDelay = 0.05,
	ChopMaxRange = 500,
	KillAuraDelay = 0.07,
	KillAuraRange = 60,
	ChestDelay = 0.2,
	CoinDelay = 0.15,
	ChestKeyword = "Chest",
	CoinKeyword = "Coin",
	TreeId = "14_12160995071",
	MobId = "2_12160995071",
	DebugLog = true,
}

local state = {
	Fly = false,
	Speed = false,
	HighJump = false,
	InfiniteJump = false,
	NoClip = false,
	AutoChop = false,
	KillAura = false,
	AutoChest = false,
	AutoCoin = false,
}

local isDestroyed = false
local connections = {}
local screenGui

local function trackConn(conn)
	if conn then
		table.insert(connections, conn)
	end
	return conn
end

local function logDebug(msg)
	if CONFIG.DebugLog and not isDestroyed then
		warn("[MENU DEBUG]: " .. tostring(msg))
	end
end

local function getCharacterParts()
	local char = player.Character
	if not char then return nil, nil, nil end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart")
	return char, humanoid, root
end

local function getBaseCFrame(obj)
	if not obj then return nil end
	if obj:IsA("BasePart") then
		return obj.CFrame
	elseif obj:IsA("Model") then
		if obj.PrimaryPart then
			return obj.PrimaryPart.CFrame
		end
		local part = obj:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.CFrame
		end
	end
	return nil
end

local function findRemotes()
	local equipEv, damageEv, chestEv, coinEv
	local container = ReplicatedStorage:FindFirstChild("RemoteEvents") or ReplicatedStorage
	for _, v in ipairs(container:GetDescendants()) do
		if v:IsA("RemoteEvent") and v.Name == "EquipItemHandle" then
			equipEv = v
		elseif v:IsA("RemoteFunction") and v.Name == "ToolDamageObject" then
			damageEv = v
		elseif v:IsA("RemoteEvent") and v.Name == "RequestOpenItemChest" then
			chestEv = v
		elseif v:IsA("RemoteFunction") and v.Name == "RequestCollectCoints" then
			coinEv = v
		end
	end
	return equipEv, damageEv, chestEv, coinEv
end

local equipEvent, damageEvent, chestEvent, coinEvent = findRemotes()

local function getAxe()
	local inv = player:FindFirstChild("Inventory")
	if inv and inv:FindFirstChild("Old Axe") then
		return inv["Old Axe"]
	end
	local backpack = player:FindFirstChild("Backpack")
	if backpack and backpack:FindFirstChild("Old Axe") then
		return backpack["Old Axe"]
	end
	local char = player.Character
	if char and char:FindFirstChild("Old Axe") then
		return char["Old Axe"]
	end
	return nil
end

-- ========================
-- 1. GIAO DIỆN MOBILE MENU
-- ========================
local oldGui = guiParent:FindFirstChild("MobileCheatMenuFull")
if oldGui then oldGui:Destroy() end

screenGui = Instance.new("ScreenGui")
screenGui.Name = "MobileCheatMenuFull"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 240, 0, 390)
mainFrame.Position = UDim2.new(0.04, 0, 0.16, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)

local stroke = Instance.new("UIStroke", mainFrame)
stroke.Color = Color3.fromRGB(70, 76, 92)
stroke.Thickness = 1

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 42)
header.BackgroundColor3 = Color3.fromRGB(15, 17, 21)
header.BorderSizePixel = 0
header.Parent = mainFrame

Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -86, 1, 0)
titleLabel.Position = UDim2.new(0, 12, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "MOBILE MENU"
titleLabel.TextColor3 = Color3.fromRGB(245, 248, 252)
titleLabel.TextSize = 14
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.new(0, 32, 0, 30)
minimizeBtn.Position = UDim2.new(1, -74, 0.5, -15)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 62)
minimizeBtn.Text = "-"
minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minimizeBtn.TextSize = 18
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.Parent = header
Instance.new("UICorner", minimizeBtn).CornerRadius = UDim.new(0, 6)

local destroyBtn = Instance.new("TextButton")
destroyBtn.Size = UDim2.new(0, 32, 0, 30)
destroyBtn.Position = UDim2.new(1, -38, 0.5, -15)
destroyBtn.BackgroundColor3 = Color3.fromRGB(165, 42, 42)
destroyBtn.Text = "X"
destroyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
destroyBtn.TextSize = 14
destroyBtn.Font = Enum.Font.GothamBold
destroyBtn.Parent = header
Instance.new("UICorner", destroyBtn).CornerRadius = UDim.new(0, 6)

-- Kéo menu mượt trên Mobile & PC
do
	local dragging = false
	local dragStart, startPos

	trackConn(header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = mainFrame.Position
		end
	end))

	trackConn(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			mainFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))

	trackConn(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end

local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Size = UDim2.new(1, -12, 1, -50)
scrollFrame.Position = UDim2.new(0, 6, 0, 46)
scrollFrame.BackgroundTransparency = 1
scrollFrame.ScrollBarThickness = 4
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.Parent = mainFrame

local layout = Instance.new("UIListLayout", scrollFrame)
layout.Padding = UDim.new(0, 7)
layout.SortOrder = Enum.SortOrder.LayoutOrder

local isMinimized = false
trackConn(minimizeBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	scrollFrame.Visible = not isMinimized
	minimizeBtn.Text = isMinimized and "+" or "-"
	mainFrame.Size = isMinimized and UDim2.new(0, 240, 0, 42) or UDim2.new(0, 240, 0, 390)
end))

local function createToggle(labelText, order, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -6, 0, 44)
	btn.LayoutOrder = order
	btn.BackgroundColor3 = Color3.fromRGB(38, 42, 52)
	btn.BorderSizePixel = 0
	btn.Text = labelText .. ": TẮT"
	btn.TextColor3 = Color3.fromRGB(225, 230, 238)
	btn.TextSize = 14
	btn.Font = Enum.Font.GothamSemibold
	btn.Parent = scrollFrame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local active = false
	trackConn(btn.MouseButton1Click:Connect(function()
		if isDestroyed then return end
		active = not active
		btn.BackgroundColor3 = active and Color3.fromRGB(32, 145, 92) or Color3.fromRGB(38, 42, 52)
		btn.Text = labelText .. (active and ": BẬT" or ": TẮT")
		logDebug(labelText .. " -> " .. (active and "BẬT" or "TẮT"))
		task.spawn(function()
			callback(active)
		end)
	end))
end

-- ========================
-- 2. LOGIC DI CHUYỂN & BAY
-- ========================
local flyBV, flyBG

local function stopFly()
	local _, humanoid, root = getCharacterParts()
	if flyBV then flyBV:Destroy() flyBV = nil end
	if flyBG then flyBG:Destroy() flyBG = nil end
	if root then
		for _, child in ipairs(root:GetChildren()) do
			if child.Name == "MenuFlyBV" or child.Name == "MenuFlyBG" then
				child:Destroy()
			end
		end
		root.AssemblyLinearVelocity = Vector3.zero
	end
	if humanoid then
		humanoid.PlatformStand = false
	end
end

local function startFly()
	if isDestroyed then return end
	local _, humanoid, root = getCharacterParts()
	if not humanoid or not root then return end
	stopFly()

	humanoid.PlatformStand = true

	local bv = Instance.new("BodyVelocity")
	bv.Name = "MenuFlyBV"
	bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
	bv.Velocity = Vector3.zero
	bv.Parent = root
	flyBV = bv

	local bg = Instance.new("BodyGyro")
	bg.Name = "MenuFlyBG"
	bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
	bg.P = 4000
	bg.CFrame = root.CFrame
	bg.Parent = root
	flyBG = bg
end

trackConn(UserInputService.JumpRequest:Connect(function()
	if isDestroyed or not state.InfiniteJump then return end
	local _, humanoid = getCharacterParts()
	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end))

trackConn(RunService.Stepped:Connect(function()
	if isDestroyed or not state.NoClip then return end
	local char = player.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = false
		end
	end
end))

trackConn(RunService.RenderStepped:Connect(function()
	if isDestroyed then return end
	local _, humanoid, root = getCharacterParts()
	if not humanoid or not root then return end

	if state.Speed and humanoid.WalkSpeed ~= CONFIG.WalkSpeed then
		humanoid.WalkSpeed = CONFIG.WalkSpeed
	end

	if state.HighJump then
		humanoid.UseJumpPower = true
		if humanoid.JumpPower ~= CONFIG.JumpPower then
			humanoid.JumpPower = CONFIG.JumpPower
		end
	end

	if state.Fly then
		if not flyBV or not flyBG or flyBV.Parent ~= root or flyBG.Parent ~= root then
			startFly()
		end

		local camera = workspace.CurrentCamera
		local moveVec = Vector3.zero
		local dir = humanoid.MoveDirection

		if dir.Magnitude > 0.05 and camera then
			local look = camera.CFrame.LookVector
			local right = camera.CFrame.RightVector
			moveVec += look * dir:Dot(look)
			moveVec += right * dir:Dot(right)
		end

		if camera then
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveVec += camera.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveVec -= camera.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveVec -= camera.CFrame.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveVec += camera.CFrame.RightVector end
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveVec += Vector3.new(0, 1, 0) end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then moveVec -= Vector3.new(0, 1, 0) end

		if moveVec.Magnitude > 0 then
			moveVec = moveVec.Unit
		end

		if flyBV then flyBV.Velocity = moveVec * CONFIG.FlySpeed end
		if flyBG and camera then
			flyBG.CFrame = CFrame.lookAt(root.Position, root.Position + camera.CFrame.LookVector)
		end
	end
end))

-- ========================
-- 3. CHẶT CÂY, KILL AURA, NHẶT RƯƠNG & NHẶT XU
-- ========================
local function getFoliageContainer()
	local map = workspace:FindFirstChild("Map")
	if map and map:FindFirstChild("Foliage") then
		return map.Foliage
	end
	return workspace:FindFirstChild("Foliage")
end

local function getCharactersContainer()
	if workspace:FindFirstChild("Characters") then
		return workspace.Characters
	end
	return workspace
end

local function getAllTreesSorted(originPos)
	local foliage = getFoliageContainer()
	if not foliage then return {} end

	local list = {}
	for _, item in ipairs(foliage:GetDescendants()) do
		if item:IsA("Model") or item:IsA("BasePart") then
			local cf = getBaseCFrame(item)
			if cf then
				local dist = (cf.Position - originPos).Magnitude
				if dist <= CONFIG.ChopMaxRange then
					table.insert(list, { obj = item, cf = cf, dist = dist })
				end
			end
		end
	end

	table.sort(list, function(a, b) return a.dist < b.dist end)
	return list
end

local function getKillAuraTargets(originPos)
	local container = getCharactersContainer()
	local myChar = player.Character
	local targets = {}

	for _, entity in ipairs(container:GetChildren()) do
		if entity ~= myChar and entity:IsA("Model") then
			local hum = entity:FindFirstChildOfClass("Humanoid")
			local cf = getBaseCFrame(entity)
			if hum and hum.Health > 0 and cf then
				local dist = (cf.Position - originPos).Magnitude
				if dist <= CONFIG.KillAuraRange then
					table.insert(targets, { obj = entity, cf = cf, dist = dist })
				end
			end
		end
	end

	table.sort(targets, function(a, b) return a.dist < b.dist end)
	return targets
end

local function getAllChests()
	local chests = {}
	local itemsFolder = workspace:FindFirstChild("Items")
	local roots = itemsFolder and { itemsFolder, workspace } or { workspace }
	local seen = {}

	for _, root in ipairs(roots) do
		for _, obj in ipairs(root:GetDescendants()) do
			if not seen[obj] and string.find(string.lower(obj.Name), string.lower(CONFIG.ChestKeyword), 1, true) then
				seen[obj] = true
				table.insert(chests, obj)
			end
		end
	end
	return chests
end

local function getAllCoins()
	local coins = {}
	local seen = {}

	for _, obj in ipairs(workspace:GetDescendants()) do
		if not seen[obj] and string.find(string.lower(obj.Name), string.lower(CONFIG.CoinKeyword), 1, true) then
			seen[obj] = true
			table.insert(coins, obj)
		end
	end

	if type(getnilinstances) == "function" then
		local ok, nilList = pcall(getnilinstances)
		if ok and type(nilList) == "table" then
			for _, obj in ipairs(nilList) do
				if not seen[obj] and string.find(string.lower(obj.Name), string.lower(CONFIG.CoinKeyword), 1, true) then
					seen[obj] = true
					table.insert(coins, obj)
				end
			end
		end
	end

	return coins
end

-- Luồng Equip mỗi 1s
task.spawn(function()
	while not isDestroyed do
		if state.AutoChop or state.KillAura then
			if not equipEvent or not damageEvent or not chestEvent or not coinEvent then
				equipEvent, damageEvent, chestEvent, coinEvent = findRemotes()
			end
			local axe = getAxe()
			if not axe then
				logDebug("Không tìm thấy Old Axe")
			elseif equipEvent then
				pcall(function()
					equipEvent:FireServer("FireAllClients", axe)
				end)
			end
		end
		task.wait(CONFIG.EquipInterval)
	end
end)

-- Luồng Auto chặt cây
task.spawn(function()
	while not isDestroyed do
		if state.AutoChop then
			if not damageEvent then equipEvent, damageEvent, chestEvent, coinEvent = findRemotes() end
			local axe = getAxe()
			local _, _, root = getCharacterParts()
			if axe and root and damageEvent then
				local trees = getAllTreesSorted(root.Position)
				for _, tree in ipairs(trees) do
					if isDestroyed or not state.AutoChop then break end
					if tree.obj and tree.obj.Parent then
						pcall(function()
							damageEvent:InvokeServer(tree.obj, axe, CONFIG.TreeId, tree.cf, false)
						end)
					end
					task.wait(CONFIG.ChopDelay)
				end
			end
		end
		task.wait(0.1)
	end
end)

-- Luồng Kill aura
task.spawn(function()
	while not isDestroyed do
		if state.KillAura then
			if not damageEvent then equipEvent, damageEvent, chestEvent, coinEvent = findRemotes() end
			local axe = getAxe()
			local _, _, root = getCharacterParts()
			if axe and root and damageEvent then
				local targets = getKillAuraTargets(root.Position)
				for _, target in ipairs(targets) do
					if isDestroyed or not state.KillAura then break end
					if target.obj and target.obj.Parent then
						pcall(function()
							damageEvent:InvokeServer(target.obj, axe, CONFIG.MobId, target.cf, false)
						end)
					end
					task.wait(CONFIG.KillAuraDelay)
				end
			end
		end
		task.wait(0.05)
	end
end)

-- Luồng Auto nhặt rương toàn map
task.spawn(function()
	while not isDestroyed do
		if state.AutoChest then
			if not chestEvent then equipEvent, damageEvent, chestEvent, coinEvent = findRemotes() end
			if chestEvent then
				local chests = getAllChests()
				for _, chest in ipairs(chests) do
					if isDestroyed or not state.AutoChest then break end
					if chest and chest.Parent then
						pcall(function()
							chestEvent:FireServer(chest)
						end)
					end
					task.wait(CONFIG.ChestDelay)
				end
			end
		end
		task.wait(0.25)
	end
end)

-- Luồng Auto nhặt xu (bao gồm cả nil instances)
task.spawn(function()
	while not isDestroyed do
		if state.AutoCoin then
			if not coinEvent then equipEvent, damageEvent, chestEvent, coinEvent = findRemotes() end
			if coinEvent then
				local coins = getAllCoins()
				for _, coin in ipairs(coins) do
					if isDestroyed or not state.AutoCoin then break end
					if coin then
						pcall(function()
							coinEvent:InvokeServer(coin)
						end)
					end
					task.wait(CONFIG.CoinDelay)
				end
			end
		end
		task.wait(0.2)
	end
end)

-- ========================
-- 4. GỠ TOÀN BỘ MENU & CHỨC NĂNG
-- ========================
local function cleanupAll()
	if isDestroyed then return end
	isDestroyed = true

	for k in pairs(state) do
		state[k] = false
	end

	stopFly()

	local char, humanoid = getCharacterParts()
	if humanoid then
		humanoid.WalkSpeed = 16
		humanoid.JumpPower = 50
		humanoid.PlatformStand = false
	end
	if char then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CanCollide = true
			end
		end
	end

	for _, conn in ipairs(connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(connections)

	if screenGui then
		pcall(function() screenGui:Destroy() end)
		screenGui = nil
	end
end

trackConn(destroyBtn.MouseButton1Click:Connect(cleanupAll))

-- ========================
-- 5. GẮN CÁC NÚT
-- ========================
createToggle("Fly", 1, function(enabled)
	state.Fly = enabled
	if enabled then startFly() else stopFly() end
end)

createToggle("Speed", 2, function(enabled)
	state.Speed = enabled
	local _, humanoid = getCharacterParts()
	if humanoid and not enabled then humanoid.WalkSpeed = 16 end
end)

createToggle("Nhảy cao", 3, function(enabled)
	state.HighJump = enabled
	local _, humanoid = getCharacterParts()
	if humanoid and not enabled then humanoid.JumpPower = 50 end
end)

createToggle("Nhảy vô tận", 4, function(enabled)
	state.InfiniteJump = enabled
end)

createToggle("Đi xuyên tường", 5, function(enabled)
	state.NoClip = enabled
end)

createToggle("Auto chặt cây", 6, function(enabled)
	state.AutoChop = enabled
end)

createToggle("Kill aura", 7, function(enabled)
	state.KillAura = enabled
end)

createToggle("Auto nhặt rương", 8, function(enabled)
	state.AutoChest = enabled
end)

createToggle("Auto nhặt xu", 9, function(enabled)
	state.AutoCoin = enabled
end)
