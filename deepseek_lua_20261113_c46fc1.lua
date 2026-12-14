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

-- ========================
-- DANH SÁCH VẬT PHẨM 99 NIGHTS IN THE FOREST (ĐÃ TÁCH BẠCH HOÀN TOÀN)
-- ========================
local WEAPON_FILTER_NAMES = {
	"old axe", "good axe", "ice axe", "strong axe", "corrupted axe", "chainsaw", "admin axe",
	"spear", "poison spear", "honey spear", "scythe spear", "trident", "katana",
	"ice sword", "infernal sword", "laser sword", "morningstar", "cultist king mace",
	"obsidiron hammer", "scythe", "vampire scythe",
	"revolver", "rifle", "tactical shotgun", "crossbow", "infernal crossbow", "blowpipe",
	"raygun", "laser cannon", "flamethrower", "throwing knife", "kunai",
	"frozen shuriken", "bouncing blade", "snowball", "snowball cannon",
}

-- 1. Nhóm Phế liệu (CHỈ phế liệu -> Scrapper, không lẫn nguyên liệu hay thức ăn)
local SCRAP_POOL_NAMES = {
	"sheet metal", "tyre", "tire", "nut", "bolt", "fan", "old radio", "radio",
	"washing machine", "old car engine", "car engine", "ufo scrap", "ufo component",
	"ufo junk", "cultist prototype", "scrap",
}

-- 2. Nhóm Nguyên liệu đốt (CHỈ nguyên liệu đốt -> MainFire, không lẫn phế liệu hay thức ăn)
local FUEL_POOL_NAMES = {
	"coal", "fuel canister", "fuel", "oil barrel", "oil", "biofuel",
	"wood", "log", "wood log", "wooden chair", "chair", "corpse",
}

-- 3. Nhóm Thức ăn riêng biệt (-> MainFire, đã loại bỏ berry)
local FOOD_POOL_NAMES = {
	"apple", "carrot", "corn", "pumpkin", "chili", "cake",
	"morsel", "steak", "ribs", "meat", "stew",
	"fish", "salmon", "swordfish", "shark",
}

-- 4. Nhóm Items trang bị / công cụ / nguyên liệu chế tạo (Auto Items -> MainFire)
local AUTO_ITEMS_POOL_NAMES = {
	"old axe", "good axe", "ice axe", "strong axe", "corrupted axe", "chainsaw", "admin axe",
	"spear", "poison spear", "honey spear", "scythe spear", "trident", "katana",
	"ice sword", "infernal sword", "laser sword", "morningstar", "cultist king mace",
	"obsidiron hammer", "scythe", "vampire scythe", "revolver", "rifle", "tactical shotgun",
	"crossbow", "infernal crossbow", "blowpipe", "raygun", "laser cannon", "flamethrower",
	"throwing knife", "kunai", "frozen shuriken", "bouncing blade", "snowball", "snowball cannon",
	"old sack", "good sack", "infernal sack", "giant sack", "sack",
	"leather body", "iron body", "thorn body", "poison armour", "poison armor",
	"alien armour", "alien armor", "obsidiron body", "vampire cloak", "riot shield", "shield",
	"old flashlight", "strong flashlight", "flashlight", "old rod", "good rod", "strong rod", "rod",
	"taming flute", "flute", "snow shovel", "shovel", "trim kit",
	"pelt", "mammoth tusk", "tusk", "antler", "cultist gem", "medallion", "seed",
}

-- Từ bị loại cứng: berry + toàn bộ từ khóa kiến trúc / sàn nhà / địa hình / công trình
local EXCLUDED_WORDS = {
	"berry", "berries",
	"floor", "ground", "baseplate", "terrain", "map", "platform", "slab", "tile",
	"wall", "roof", "ceiling", "stair", "stairs", "step", "bridge", "road", "path",
	"building", "house", "cabin", "shed", "tower", "bunker", "gate", "door", "window", "fence", "pillar",
	"tree", "foliage", "bush", "grass", "rock", "stone", "boulder", "cliff", "water",
	"mainfire", "campfire", "bonfire", "scrapper", "grinder", "bench", "anvil", "chest", "spawner", "spawn",
}

local CONFIG = {
	WalkSpeed = 40,
	JumpPower = 95,
	FlySpeed = 55,
	MapScanSpeed = 95,
	MapScanRadius = 420,
	MapScanHeight = 45,

	-- Thả vật phẩm
	DropHeight = 14,
	DropHeightStagger = 2,
	DropSpread = 1.6,
	DropMaxRadius = 5,
	DropFallSpeed = 45,
	DropSpin = 3,
	DropStepDelay = 0.04,
	DropClaimDelay = 0.04,
	DropReleaseDelay = 0.15,
	DropSkipRadius = 4,
	DropSkipHeight = 6,
	MaxItemPartSize = 28,    -- Giới hạn kích thước tối đa (studs) để chặn tuyệt đối sàn nhà / tường / part lớn

	AutoLoopDelay = 1.2,
	EquipInterval = 1.0,
	ChopDelay = 0.05,
	ChopMaxRange = 600,
	KillAuraDelay = 0.07,
	KillAuraRange = 65,
	ChestDelay = 0.2,
	CoinDelay = 0.15,
	ChestKeyword = "Chest",
	CoinKeyword = "Coin",
	TreeId = "14_12160995071",
	MobId = "2_12160995071",
	DebugLog = false,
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
	AutoExploreMap = false,
	AutoItems = false,
	AutoFood = false,
	AutoFuel = false,
	AutoScrap = false,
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
		warn("[99N MENU]: " .. tostring(msg))
	end
end

-- ========================
-- BỘ LỌC THEO TỪ NGUYÊN (word-boundary)
-- ========================
local function normalizeName(name)
	local s = tostring(name or "")
	s = s:gsub("(%l)(%u)", "%1 %2")
	s = s:gsub("(%u)(%u%l)", "%1 %2")
	s = string.lower(s)
	s = s:gsub("[^%a]+", " ")
	return " " .. s .. " "
end

local function compileKeywords(list)
	local out, seen = {}, {}
	for _, kw in ipairs(list) do
		local single = " " .. kw .. " "
		if not seen[single] then
			seen[single] = true
			table.insert(out, single)
			table.insert(out, " " .. kw .. "s ")
		end
	end
	return out
end

local function matchesCompiled(name, compiled)
	local n = normalizeName(name)
	for _, pattern in ipairs(compiled) do
		if string.find(n, pattern, 1, true) then
			return true
		end
	end
	return false
end

local WEAPON_C = compileKeywords(WEAPON_FILTER_NAMES)
local SCRAP_C = compileKeywords(SCRAP_POOL_NAMES)
local FUEL_C = compileKeywords(FUEL_POOL_NAMES)
local FOOD_C = compileKeywords(FOOD_POOL_NAMES)
local AUTO_ITEMS_C = compileKeywords(AUTO_ITEMS_POOL_NAMES)
local EXCLUDED_C = compileKeywords(EXCLUDED_WORDS)

local function getItemParts(obj)
	local parts = {}
	if obj:IsA("BasePart") then
		table.insert(parts, obj)
	end
	for _, d in ipairs(obj:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	return parts
end

-- Bộ lọc cứng: loại bỏ sàn nhà, công trình, part tĩnh cố định của map
local function isValidMovableItem(obj)
	if not obj or not obj.Parent then return false end
	if not (obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Tool")) then
		return false
	end

	-- Loại bỏ các đối tượng thuộc Terrain hoặc nhân vật người chơi
	if obj:IsA("Terrain") or Players:GetPlayerFromCharacter(obj) then
		return false
	end

	-- Kiểm tra từ khóa cấm cứng (sàn nhà, tường, mái, công trình, berry...)
	if matchesCompiled(obj.Name, EXCLUDED_C) then
		return false
	end

	-- Nếu đối tượng có Humanoid còn sống (quái/NPC chưa chết) thì không kéo nhầm như item
	local hum = obj:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		return false
	end

	local parts = getItemParts(obj)
	if #parts == 0 then
		return false
	end

	-- Kiểm tra kích thước part & trạng thái cố định cứng (sàn nhà, tường, bệ tĩnh)
	local hasInteractive = obj:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
		or obj:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
		or obj:FindFirstChildWhichIsA("DragDetector", true) ~= nil
		or obj:IsA("Tool")

	local allAnchored = true
	for _, p in ipairs(parts) do
		local sz = p.Size
		if sz.X > CONFIG.MaxItemPartSize or sz.Y > CONFIG.MaxItemPartSize or sz.Z > CONFIG.MaxItemPartSize then
			return false
		end
		if not p.Anchored then
			allAnchored = false
		end
	end

	-- Part đứng lẻ bị neo cứng (Anchored) và không có tương tác nhặt/kéo -> chắc chắn là part tĩnh của map
	if obj:IsA("BasePart") and allAnchored and not hasInteractive then
		return false
	end

	return true
end

local function isItemAccepted(obj, compiledPool)
	if not isValidMovableItem(obj) then return false end
	return matchesCompiled(obj.Name, compiledPool)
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
	elseif obj:IsA("Tool") then
		local handle = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart", true)
		if handle then
			return handle.CFrame
		end
	end
	return nil
end

local function setObjectCFrame(obj, targetCF)
	if not obj or not targetCF then return end
	if obj:IsA("Tool") then
		local handle = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart", true)
		if handle then
			handle.AssemblyLinearVelocity = Vector3.zero
			handle.CFrame = targetCF
		end
	elseif obj:IsA("PVInstance") then
		for _, p in ipairs(obj:GetDescendants()) do
			if p:IsA("BasePart") then
				p.AssemblyLinearVelocity = Vector3.zero
			end
		end
		if obj:IsA("BasePart") then
			obj.AssemblyLinearVelocity = Vector3.zero
		end
		obj:PivotTo(targetCF)
	end
end

-- Xác định vị trí chính giữa của MainFire
local function findMainFireCenter()
	for _, obj in ipairs(workspace:GetDescendants()) do
		if (obj:IsA("Model") or obj:IsA("BasePart")) and string.lower(obj.Name) == "mainfire" then
			local cf = getBaseCFrame(obj)
			if cf then
				return cf.Position
			end
		end
	end
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("Model") or obj:IsA("BasePart") then
			local n = string.lower(obj.Name)
			if string.find(n, "mainfire", 1, true) or string.find(n, "campfire", 1, true) then
				local cf = getBaseCFrame(obj)
				if cf then
					return cf.Position
				end
			end
		end
	end
	local _, _, root = getCharacterParts()
	return root and root.Position or Vector3.zero
end

-- Xác định vị trí chính giữa của Scrapper
local function findScrapperCenter()
	for _, obj in ipairs(workspace:GetDescendants()) do
		if (obj:IsA("Model") or obj:IsA("BasePart")) and string.lower(obj.Name) == "scrapper" then
			local cf = getBaseCFrame(obj)
			if cf then
				return cf.Position
			end
		end
	end
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("Model") or obj:IsA("BasePart") then
			local n = string.lower(obj.Name)
			if string.find(n, "scrapper", 1, true) or string.find(n, "grinder", 1, true) then
				local cf = getBaseCFrame(obj)
				if cf then
					return cf.Position
				end
			end
		end
	end
	return findMainFireCenter()
end

-- ========================
-- THẢ VẬT PHẨM RƠI VẬT LÝ
-- ========================
local dragStartEvent, dragStopEvent

local function findDragRemotes()
	local container = ReplicatedStorage:FindFirstChild("RemoteEvents") or ReplicatedStorage
	for _, v in ipairs(container:GetDescendants()) do
		if v:IsA("RemoteEvent") then
			if v.Name == "RequestStartDraggingItem" then
				dragStartEvent = v
			elseif v.Name == "StopDraggingItem" then
				dragStopEvent = v
			end
		end
	end
end

local function releaseToPhysics(parts)
	local spin = CONFIG.DropSpin
	for _, part in ipairs(parts) do
		part.Anchored = false
		part.CanCollide = true
		part.AssemblyLinearVelocity = Vector3.new(0, -CONFIG.DropFallSpeed, 0)
		part.AssemblyAngularVelocity = Vector3.new(
			(math.random() - 0.5) * spin,
			(math.random() - 0.5) * spin,
			(math.random() - 0.5) * spin
		)
	end
end

local function dropOneItem(obj, dropPos)
	local parts = getItemParts(obj)
	if #parts == 0 then return false end

	if dragStartEvent then
		pcall(function() dragStartEvent:FireServer(obj) end)
		task.wait(CONFIG.DropClaimDelay)
	end

	local ok = pcall(function()
		if obj:IsA("Tool") then
			local handle = obj:FindFirstChild("Handle") or parts[1]
			handle.CFrame = CFrame.new(dropPos)
		else
			obj:PivotTo(CFrame.new(dropPos))
		end
		releaseToPhysics(parts)
	end)

	if dragStopEvent then
		task.delay(CONFIG.DropReleaseDelay, function()
			pcall(function() dragStopEvent:FireServer(obj) end)
		end)
	end

	return ok
end

local function dropItemsFromAboveToCenter(compiledPool, centerPos, label, shouldStopFn)
	local itemsFolder = workspace:FindFirstChild("Items")
	if not itemsFolder then
		logDebug(tostring(label) .. ": không thấy workspace.Items")
		return 0
	end

	if not dragStartEvent or not dragStopEvent then
		findDragRemotes()
	end

	local droppedCount = 0

	for _, obj in ipairs(itemsFolder:GetChildren()) do
		if isDestroyed or (shouldStopFn and shouldStopFn()) then
			break
		end
		if isItemAccepted(obj, compiledPool) then
			local cf = getBaseCFrame(obj)
			if cf then
				local offset = cf.Position - centerPos
				local flatDist = Vector3.new(offset.X, 0, offset.Z).Magnitude
				local alreadyThere = flatDist <= CONFIG.DropSkipRadius and math.abs(offset.Y) <= CONFIG.DropSkipHeight

				if not alreadyThere then
					local n = droppedCount + 1
					local angle = n * 2.399963
					local radius = math.min(CONFIG.DropSpread * math.sqrt(n), CONFIG.DropMaxRadius)
					local dropPos = centerPos + Vector3.new(
						math.cos(angle) * radius,
						CONFIG.DropHeight + (n % 4) * CONFIG.DropHeightStagger,
						math.sin(angle) * radius
					)

					if dropOneItem(obj, dropPos) then
						droppedCount += 1
					end
					if CONFIG.DropStepDelay > 0 then
						task.wait(CONFIG.DropStepDelay)
					end
				end
			end
		end
	end

	logDebug(tostring(label) .. ": thả " .. tostring(droppedCount) .. " vật phẩm")
	return droppedCount
end

-- ========================
-- BỘ LỌC VŨ KHÍ TRONG BALO
-- ========================
local function getFilteredWeaponsInBag()
	local found = {}
	local containers = {
		player:FindFirstChild("Backpack"),
		player:FindFirstChild("Inventory"),
		player.Character,
	}

	for _, bag in ipairs(containers) do
		if bag then
			for _, item in ipairs(bag:GetChildren()) do
				if matchesCompiled(item.Name, WEAPON_C) then
					table.insert(found, item)
				end
			end
		end
	end

	return found
end

local function getActiveWeapon()
	local weapons = getFilteredWeaponsInBag()
	if #weapons > 0 then
		return weapons[1], weapons
	end
	return nil, {}
end

-- ========================
-- TỰ DÒ REMOTES
-- ========================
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
findDragRemotes()

-- ========================
-- 1. GIAO DIỆN 2 CỘT + TABS
-- ========================
local oldGui = guiParent:FindFirstChild("NinetyNineNightsMenu")
if oldGui then oldGui:Destroy() end

screenGui = Instance.new("ScreenGui")
screenGui.Name = "NinetyNineNightsMenu"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

local MENU_W, MENU_H = 330, 380
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, MENU_W, 0, MENU_H)
mainFrame.Position = UDim2.new(0.03, 0, 0.14, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)

local stroke = Instance.new("UIStroke", mainFrame)
stroke.Color = Color3.fromRGB(68, 74, 90)
stroke.Thickness = 1

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 40)
header.BackgroundColor3 = Color3.fromRGB(14, 16, 20)
header.BorderSizePixel = 0
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -90, 1, 0)
titleLabel.Position = UDim2.new(0, 12, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "99 NIGHTS • MOBILE"
titleLabel.TextColor3 = Color3.fromRGB(245, 248, 252)
titleLabel.TextSize = 13
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = header

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.new(0, 32, 0, 28)
minimizeBtn.Position = UDim2.new(1, -74, 0.5, -14)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(44, 49, 60)
minimizeBtn.Text = "-"
minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minimizeBtn.TextSize = 16
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.Parent = header
Instance.new("UICorner", minimizeBtn).CornerRadius = UDim.new(0, 6)

local destroyBtn = Instance.new("TextButton")
destroyBtn.Size = UDim2.new(0, 32, 0, 28)
destroyBtn.Position = UDim2.new(1, -38, 0.5, -14)
destroyBtn.BackgroundColor3 = Color3.fromRGB(168, 42, 42)
destroyBtn.Text = "X"
destroyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
destroyBtn.TextSize = 13
destroyBtn.Font = Enum.Font.GothamBold
destroyBtn.Parent = header
Instance.new("UICorner", destroyBtn).CornerRadius = UDim.new(0, 6)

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

local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -16, 0, 32)
tabBar.Position = UDim2.new(0, 8, 0, 46)
tabBar.BackgroundColor3 = Color3.fromRGB(17, 19, 25)
tabBar.BorderSizePixel = 0
tabBar.Parent = mainFrame
Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 7)

local tabLayout = Instance.new("UIListLayout", tabBar)
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 4)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder

local contentArea = Instance.new("Frame")
contentArea.Size = UDim2.new(1, -16, 1, -86)
contentArea.Position = UDim2.new(0, 8, 0, 82)
contentArea.BackgroundTransparency = 1
contentArea.Parent = mainFrame

local isMinimized = false
trackConn(minimizeBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	tabBar.Visible = not isMinimized
	contentArea.Visible = not isMinimized
	minimizeBtn.Text = isMinimized and "+" or "-"
	mainFrame.Size = isMinimized and UDim2.new(0, MENU_W, 0, 40) or UDim2.new(0, MENU_W, 0, MENU_H)
end))

local tabFrames = {}
local tabButtons = {}

local function createTabPage(tabName, order)
	local tabBtn = Instance.new("TextButton")
	tabBtn.Size = UDim2.new(1 / 3, -3, 1, 0)
	tabBtn.LayoutOrder = order
	tabBtn.BackgroundColor3 = Color3.fromRGB(36, 40, 50)
	tabBtn.BorderSizePixel = 0
	tabBtn.Text = tabName
	tabBtn.TextColor3 = Color3.fromRGB(220, 226, 234)
	tabBtn.TextSize = 12
	tabBtn.Font = Enum.Font.GothamBold
	tabBtn.Parent = tabBar
	Instance.new("UICorner", tabBtn).CornerRadius = UDim.new(0, 6)

	local twoColFrame = Instance.new("Frame")
	twoColFrame.Size = UDim2.new(1, 0, 1, 0)
	twoColFrame.BackgroundTransparency = 1
	twoColFrame.Visible = false
	twoColFrame.Parent = contentArea

	local leftCol = Instance.new("ScrollingFrame")
	leftCol.Name = "LeftCol"
	leftCol.Size = UDim2.new(0.5, -4, 1, 0)
	leftCol.Position = UDim2.new(0, 0, 0, 0)
	leftCol.BackgroundTransparency = 1
	leftCol.ScrollBarThickness = 3
	leftCol.CanvasSize = UDim2.new(0, 0, 0, 0)
	leftCol.AutomaticCanvasSize = Enum.AutomaticSize.Y
	leftCol.Parent = twoColFrame

	local rightCol = Instance.new("ScrollingFrame")
	rightCol.Name = "RightCol"
	rightCol.Size = UDim2.new(0.5, -4, 1, 0)
	rightCol.Position = UDim2.new(0.5, 4, 0, 0)
	rightCol.BackgroundTransparency = 1
	rightCol.ScrollBarThickness = 3
	rightCol.CanvasSize = UDim2.new(0, 0, 0, 0)
	rightCol.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rightCol.Parent = twoColFrame

	local lLayout = Instance.new("UIListLayout", leftCol)
	lLayout.Padding = UDim.new(0, 6)
	lLayout.SortOrder = Enum.SortOrder.LayoutOrder

	local rLayout = Instance.new("UIListLayout", rightCol)
	rLayout.Padding = UDim.new(0, 6)
	rLayout.SortOrder = Enum.SortOrder.LayoutOrder

	tabFrames[tabName] = twoColFrame
	tabButtons[tabName] = tabBtn

	trackConn(tabBtn.MouseButton1Click:Connect(function()
		for name, page in pairs(tabFrames) do
			page.Visible = (name == tabName)
			tabButtons[name].BackgroundColor3 = (name == tabName)
				and Color3.fromRGB(48, 118, 205)
				or Color3.fromRGB(36, 40, 50)
		end
	end))

	return leftCol, rightCol
end

local function addToggleToCol(parentCol, labelText, order, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -4, 0, 40)
	btn.LayoutOrder = order
	btn.BackgroundColor3 = Color3.fromRGB(36, 40, 50)
	btn.BorderSizePixel = 0
	btn.Text = labelText .. ": TẮT"
	btn.TextColor3 = Color3.fromRGB(228, 232, 240)
	btn.TextSize = 12
	btn.TextWrapped = true
	btn.Font = Enum.Font.GothamSemibold
	btn.Parent = parentCol
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

	local active = false
	trackConn(btn.MouseButton1Click:Connect(function()
		if isDestroyed then return end
		active = not active
		btn.BackgroundColor3 = active and Color3.fromRGB(32, 145, 92) or Color3.fromRGB(36, 40, 50)
		btn.Text = labelText .. (active and ": BẬT" or ": TẮT")
		task.spawn(function()
			callback(active)
		end)
	end))
end

local function addActionToCol(parentCol, labelText, order, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -4, 0, 40)
	btn.LayoutOrder = order
	btn.BackgroundColor3 = Color3.fromRGB(54, 62, 82)
	btn.BorderSizePixel = 0
	btn.Text = labelText
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextSize = 12
	btn.TextWrapped = true
	btn.Font = Enum.Font.GothamBold
	btn.Parent = parentCol
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

	trackConn(btn.MouseButton1Click:Connect(function()
		if isDestroyed then return end
		task.spawn(function()
			callback()
		end)
	end))
end

local c1L, c1R = createTabPage("Chính", 1)
local c2L, c2R = createTabPage("Farm & TP", 2)
local c3L, c3R = createTabPage("Hệ thống", 3)

tabFrames["Chính"].Visible = true
tabButtons["Chính"].BackgroundColor3 = Color3.fromRGB(48, 118, 205)

-- ========================
-- 2. LOGIC DI CHUYỂN, BAY & MỞ MAP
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
	if isDestroyed or not (state.NoClip or state.AutoExploreMap) then return end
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

	if state.Fly and not state.AutoExploreMap then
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

task.spawn(function()
	local angle = 0
	local radiusStep = 45
	while not isDestroyed do
		if state.AutoExploreMap then
			local _, humanoid, root = getCharacterParts()
			if humanoid and root then
				humanoid.PlatformStand = true
				local center = findMainFireCenter()
				angle += 0.28
				local currentRadius = 60 + ((angle * radiusStep) % CONFIG.MapScanRadius)
				local targetPos = Vector3.new(
					center.X + math.cos(angle) * currentRadius,
					center.Y + CONFIG.MapScanHeight,
					center.Z + math.sin(angle) * currentRadius
				)
				local dir = (targetPos - root.Position)
				if dir.Magnitude > 1 then
					root.CFrame = CFrame.lookAt(root.Position:Lerp(targetPos, 0.25), targetPos)
					root.AssemblyLinearVelocity = dir.Unit * CONFIG.MapScanSpeed
				end
			end
		end
		task.wait(0.06)
	end
end)

-- ========================
-- 3. CHẶT CÂY, KILL AURA, RƯƠNG, XU & TP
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

task.spawn(function()
	while not isDestroyed do
		if state.AutoChop or state.KillAura then
			if not equipEvent or not damageEvent or not chestEvent or not coinEvent then
				equipEvent, damageEvent, chestEvent, coinEvent = findRemotes()
			end
			local weapon = getActiveWeapon()
			if weapon and equipEvent then
				pcall(function()
					equipEvent:FireServer("FireAllClients", weapon)
				end)
			end
		end
		task.wait(CONFIG.EquipInterval)
	end
end)

task.spawn(function()
	while not isDestroyed do
		if state.AutoChop then
			if not damageEvent then equipEvent, damageEvent, chestEvent, coinEvent = findRemotes() end
			local weapon = getActiveWeapon()
			local _, _, root = getCharacterParts()
			if weapon and root and damageEvent then
				local trees = getAllTreesSorted(root.Position)
				for _, tree in ipairs(trees) do
					if isDestroyed or not state.AutoChop then break end
					if tree.obj and tree.obj.Parent then
						pcall(function()
							damageEvent:InvokeServer(tree.obj, weapon, CONFIG.TreeId, tree.cf, false)
						end)
					end
					task.wait(CONFIG.ChopDelay)
				end
			end
		end
		task.wait(0.1)
	end
end)

task.spawn(function()
	while not isDestroyed do
		if state.KillAura then
			if not damageEvent then equipEvent, damageEvent, chestEvent, coinEvent = findRemotes() end
			local weapon = getActiveWeapon()
			local _, _, root = getCharacterParts()
			if weapon and root and damageEvent then
				local targets = getKillAuraTargets(root.Position)
				for _, target in ipairs(targets) do
					if isDestroyed or not state.KillAura then break end
					if target.obj and target.obj.Parent then
						pcall(function()
							damageEvent:InvokeServer(target.obj, weapon, CONFIG.MobId, target.cf, false)
						end)
					end
					task.wait(CONFIG.KillAuraDelay)
				end
			end
		end
		task.wait(0.05)
	end
end)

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

-- Luồng Auto Items (tự động hoàn toàn -> MainFire)
task.spawn(function()
	while not isDestroyed do
		if state.AutoItems then
			dropItemsFromAboveToCenter(
				AUTO_ITEMS_C,
				findMainFireCenter(),
				"Auto Items -> MainFire",
				function() return not state.AutoItems end
			)
		end
		task.wait(CONFIG.AutoLoopDelay)
	end
end)

-- Luồng Auto thức ăn riêng biệt (-> MainFire)
task.spawn(function()
	while not isDestroyed do
		if state.AutoFood then
			dropItemsFromAboveToCenter(
				FOOD_C,
				findMainFireCenter(),
				"Auto Thức ăn -> MainFire",
				function() return not state.AutoFood end
			)
		end
		task.wait(CONFIG.AutoLoopDelay)
	end
end)

-- Luồng Auto nguyên liệu đốt (-> MainFire, không dính phế liệu hay thức ăn)
task.spawn(function()
	while not isDestroyed do
		if state.AutoFuel then
			dropItemsFromAboveToCenter(
				FUEL_C,
				findMainFireCenter(),
				"Auto Nguyên liệu -> MainFire",
				function() return not state.AutoFuel end
			)
		end
		task.wait(CONFIG.AutoLoopDelay)
	end
end)

-- Luồng Auto phế liệu (-> Scrapper, không dính nguyên liệu đốt hay thức ăn)
task.spawn(function()
	while not isDestroyed do
		if state.AutoScrap then
			dropItemsFromAboveToCenter(
				SCRAP_C,
				findScrapperCenter(),
				"Auto Phế liệu -> Scrapper",
				function() return not state.AutoScrap end
			)
		end
		task.wait(CONFIG.AutoLoopDelay)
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
-- 5. GẮN CÁC NÚT VÀO 2 CỘT
-- ========================
addToggleToCol(c1L, "Fly", 1, function(enabled)
	state.Fly = enabled
	if enabled and not state.AutoExploreMap then startFly() else stopFly() end
end)

addToggleToCol(c1L, "Speed", 2, function(enabled)
	state.Speed = enabled
	local _, humanoid = getCharacterParts()
	if humanoid and not enabled then humanoid.WalkSpeed = 16 end
end)

addToggleToCol(c1L, "Nhảy cao", 3, function(enabled)
	state.HighJump = enabled
	local _, humanoid = getCharacterParts()
	if humanoid and not enabled then humanoid.JumpPower = 50 end
end)

addToggleToCol(c1L, "Nhảy vô tận", 4, function(enabled)
	state.InfiniteJump = enabled
end)

addToggleToCol(c1L, "Đi xuyên tường", 5, function(enabled)
	state.NoClip = enabled
end)

addToggleToCol(c1R, "Kill aura", 1, function(enabled)
	state.KillAura = enabled
end)

addToggleToCol(c1R, "Auto chặt cây", 2, function(enabled)
	state.AutoChop = enabled
end)

addToggleToCol(c1R, "Auto nhặt rương", 3, function(enabled)
	state.AutoChest = enabled
end)

addToggleToCol(c1R, "Auto nhặt xu", 4, function(enabled)
	state.AutoCoin = enabled
end)

addToggleToCol(c2L, "Auto mở map", 1, function(enabled)
	state.AutoExploreMap = enabled
	if not enabled then
		local _, humanoid, root = getCharacterParts()
		if humanoid then humanoid.PlatformStand = false end
		if root then root.AssemblyLinearVelocity = Vector3.zero end
	end
end)

addToggleToCol(c2L, "Auto Items", 2, function(enabled)
	state.AutoItems = enabled
end)

addToggleToCol(c2L, "Auto thức ăn", 3, function(enabled)
	state.AutoFood = enabled
end)

addToggleToCol(c2R, "Auto nguyên liệu", 1, function(enabled)
	state.AutoFuel = enabled
end)

addToggleToCol(c2R, "Auto phế liệu", 2, function(enabled)
	state.AutoScrap = enabled
end)

addActionToCol(c3L, "Về MainFire", 1, function()
	local _, _, root = getCharacterParts()
	if root then
		setObjectCFrame(root, CFrame.new(findMainFireCenter() + Vector3.new(0, 3, 0)))
	end
end)

addActionToCol(c3R, "Ẩn & Gỡ toàn bộ", 1, function()
	cleanupAll()
end)
