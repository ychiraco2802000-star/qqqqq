--[[
    Frozen Hop Menu - Blox Fruits (Sea 3)
    Chỉ làm một việc: hop server cho tới khi có Frozen Island / Leviathan rồi dừng lại.
    Không tải script nào khác, không làm rối mã.

    Muốn tự chạy lại sau mỗi lần teleport: upload file này lên GitHub,
    rồi dán link raw vào SCRIPT_URL bên dưới.
]]

------------------------- CẤU HÌNH -------------------------
local SCRIPT_URL = "https://raw.githubusercontent.com/ychiraco2802000-star/qqqqq/refs/heads/main/frozenhop.lua"
local SAVE_FILE = "FrozenHop.json"
local NOT_SEA3 = { [2753915549] = true, [4442272183] = true } -- Sea 1 và Sea 2
local EVENTS = {
	{ name = "Frozen Island (Leviathan)", keyword = "frozen" },
}
------------------------------------------------------------

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

-- ====================== LƯU CÀI ĐẶT ======================
local settings = { autoHop = false, keyword = EVENTS[1].keyword, delay = 6, visited = {} }

local function save()
	if writefile then
		pcall(function()
			writefile(SAVE_FILE, HttpService:JSONEncode(settings))
		end)
	end
end

if isfile and readfile and isfile(SAVE_FILE) then
	local ok, data = pcall(function()
		return HttpService:JSONDecode(readfile(SAVE_FILE))
	end)
	if ok and type(data) == "table" then
		for k, v in pairs(data) do
			settings[k] = v
		end
	end
end
if type(settings.visited) ~= "table" then
	settings.visited = {}
end
-- bỏ server đã hop quá 30 phút
for id, t in pairs(settings.visited) do
	if type(t) ~= "number" or os.time() - t > 1800 then
		settings.visited[id] = nil
	end
end

-- ====================== TIỆN ÍCH UI ======================
local C = {
	bg = Color3.fromRGB(24, 24, 27),
	panel = Color3.fromRGB(34, 34, 38),
	item = Color3.fromRGB(48, 48, 55),
	accent = Color3.fromRGB(99, 102, 241),
	text = Color3.fromRGB(235, 235, 240),
	sub = Color3.fromRGB(150, 150, 160),
	ok = Color3.fromRGB(80, 200, 120),
	bad = Color3.fromRGB(240, 90, 90),
}

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function round(o, r)
	new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o)
end

local function pad(o, left)
	new("UIPadding", { PaddingLeft = UDim.new(0, left or 12) }, o)
end

local function label(parent, text, size, pos, sz, font, color)
	return new("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		Position = pos,
		Size = sz,
		Font = font or Enum.Font.Gotham,
		TextColor3 = color or C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}, parent)
end

local function button(parent, text, pos, sz, bg)
	local b = new("TextButton", {
		Text = text,
		Position = pos,
		Size = sz,
		BackgroundColor3 = bg or C.item,
		TextColor3 = C.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		BorderSizePixel = 0,
	}, parent)
	round(b)
	return b
end

local function textbox(parent, text, pos)
	local t = new("TextBox", {
		Text = text,
		Position = pos,
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundColor3 = C.panel,
		TextColor3 = C.text,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	round(t)
	pad(t)
	return t
end

-- ====================== TẠO GUI ======================
-- xoá bản cũ nếu chạy lại
for _, p in ipairs({ (gethui and gethui()) or game:GetService("CoreGui"), LocalPlayer:FindFirstChild("PlayerGui") }) do
	if p then
		local old = p:FindFirstChild("FrozenHopMenu")
		if old then
			old:Destroy()
		end
	end
end

local gui = new("ScreenGui", { Name = "FrozenHopMenu", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local parented = pcall(function()
	gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not parented or not gui.Parent then
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local main = new("Frame", {
	Name = "Main",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(560, 390),
	BackgroundColor3 = C.bg,
	BorderSizePixel = 0,
	Active = true,
}, gui)
round(main, 12)

-- thanh tiêu đề (kéo để di chuyển)
local titleBar = new("Frame", { Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1 }, main)
label(titleBar, "Frozen Hop", 18, UDim2.fromOffset(20, 0), UDim2.fromOffset(110, 48), Enum.Font.GothamBold)
label(titleBar, "Menu Hop", 12, UDim2.fromOffset(130, 3), UDim2.fromOffset(100, 48), Enum.Font.Gotham, C.sub)

local minBtn = button(titleBar, "-", UDim2.new(1, -80, 0, 10), UDim2.fromOffset(28, 28), C.panel)
local closeBtn = button(titleBar, "x", UDim2.new(1, -44, 0, 10), UDim2.fromOffset(28, 28), C.panel)

do
	local dragging, startInput, startPos = false, nil, nil
	titleBar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, startInput, startPos = true, i.Position, main.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - startInput
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

-- nút nổi để mở/ẩn menu
local floatBtn = button(gui, "FH", UDim2.new(1, -64, 0, 16), UDim2.fromOffset(44, 44), C.panel)
floatBtn.Font = Enum.Font.GothamBold
floatBtn.MouseButton1Click:Connect(function()
	main.Visible = not main.Visible
end)
minBtn.MouseButton1Click:Connect(function()
	main.Visible = false
end)
closeBtn.MouseButton1Click:Connect(function()
	gui:Destroy()
end)

-- sidebar + nội dung
local side = new("Frame", { Position = UDim2.fromOffset(12, 56), Size = UDim2.new(0, 150, 1, -68), BackgroundTransparency = 1 }, main)
local content = new("Frame", { Position = UDim2.fromOffset(176, 56), Size = UDim2.new(1, -188, 1, -68), BackgroundTransparency = 1 }, main)

local pages, tabs = {}, {}
local function addTab(name, order)
	local b = button(side, name, UDim2.fromOffset(0, (order - 1) * 46), UDim2.new(1, 0, 0, 38), C.panel)
	b.TextXAlignment = Enum.TextXAlignment.Left
	pad(b, 16)
	local page = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, content)
	pages[name], tabs[name] = page, b
	b.MouseButton1Click:Connect(function()
		for n, p in pairs(pages) do
			p.Visible = (n == name)
			tabs[n].BackgroundColor3 = (n == name) and C.item or C.panel
		end
	end)
	return page
end

local pageHop = addTab("Auto Hop", 1)
local pageSet = addTab("Settings", 2)
pageHop.Visible = true
tabs["Auto Hop"].BackgroundColor3 = C.item

-- ====================== TRANG AUTO HOP ======================
label(pageHop, "Auto Hop", 24, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 32), Enum.Font.GothamBold)

local currentEvent = EVENTS[1]
local dd = button(pageHop, "Select Event: " .. currentEvent.name, UDim2.fromOffset(0, 44), UDim2.new(1, 0, 0, 40), C.panel)
dd.TextXAlignment = Enum.TextXAlignment.Left
pad(dd, 14)

local list = new("Frame", {
	Position = UDim2.fromOffset(0, 88),
	Size = UDim2.new(1, 0, 0, #EVENTS * 38 + 8),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 10,
}, pageHop)
round(list)

local keywordBox -- khai báo trước, tạo ở trang Settings
for i, ev in ipairs(EVENTS) do
	local o = button(list, ev.name, UDim2.fromOffset(6, 6 + (i - 1) * 38), UDim2.new(1, -12, 0, 32), C.item)
	o.ZIndex = 11
	o.MouseButton1Click:Connect(function()
		currentEvent = ev
		settings.keyword = ev.keyword
		if keywordBox then
			keywordBox.Text = ev.keyword
		end
		dd.Text = "Select Event: " .. ev.name
		list.Visible = false
		save()
	end)
end
dd.MouseButton1Click:Connect(function()
	list.Visible = not list.Visible
end)

-- công tắc Auto Hop
local row = new("Frame", { Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.panel, BorderSizePixel = 0 }, pageHop)
round(row)
label(row, "Auto Hop Selected Event", 14, UDim2.fromOffset(14, 0), UDim2.new(1, -80, 1, 0))
local sw = new("TextButton", {
	Text = "",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.5, 0),
	Size = UDim2.fromOffset(44, 22),
	BackgroundColor3 = C.item,
	BorderSizePixel = 0,
	AutoButtonColor = false,
}, row)
round(sw, 11)
local knob = new("Frame", { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, sw)
round(knob, 9)

local function setSwitch(on)
	TweenService:Create(sw, TweenInfo.new(0.15), { BackgroundColor3 = on and C.accent or C.item }):Play()
	TweenService:Create(knob, TweenInfo.new(0.15), { Position = on and UDim2.fromOffset(24, 2) or UDim2.fromOffset(2, 2) }):Play()
end

-- khung trạng thái
local statusBox = new("Frame", { Position = UDim2.fromOffset(0, 148), Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = C.panel, BorderSizePixel = 0 }, pageHop)
round(statusBox)
local statusLbl = label(statusBox, "Idle", 14, UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, 0), Enum.Font.GothamMedium, C.sub)
local function setStatus(text, color)
	statusLbl.Text = text
	statusLbl.TextColor3 = color or C.sub
end

local hopOnceBtn = button(pageHop, "Hop Now (one time)", UDim2.fromOffset(0, 222), UDim2.new(1, 0, 0, 38), C.item)

local noteText = (SCRIPT_URL == "")
		and "SCRIPT_URL is empty: auto hop will stop after each teleport. Set SCRIPT_URL at the top of the script."
	or "Auto resume after teleport: ON"
label(pageHop, noteText, 12, UDim2.fromOffset(0, 270), UDim2.new(1, 0, 0, 44), Enum.Font.Gotham, C.sub)

-- ====================== TRANG SETTINGS ======================
label(pageSet, "Settings", 24, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 32), Enum.Font.GothamBold)

label(pageSet, "Island name keyword", 13, UDim2.fromOffset(0, 44), UDim2.new(1, 0, 0, 18), Enum.Font.Gotham, C.sub)
keywordBox = textbox(pageSet, settings.keyword, UDim2.fromOffset(0, 66))
keywordBox.FocusLost:Connect(function()
	local t = keywordBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
	if t ~= "" then
		settings.keyword = t
		save()
	else
		keywordBox.Text = settings.keyword
	end
end)

label(pageSet, "Wait after teleport (seconds, 3-30)", 13, UDim2.fromOffset(0, 112), UDim2.new(1, 0, 0, 18), Enum.Font.Gotham, C.sub)
local delayBox = textbox(pageSet, tostring(settings.delay), UDim2.fromOffset(0, 134))
delayBox.FocusLost:Connect(function()
	local n = tonumber(delayBox.Text)
	if n then
		settings.delay = math.clamp(n, 3, 30)
		save()
	end
	delayBox.Text = tostring(settings.delay)
end)

local clearBtn = button(pageSet, "Clear visited servers", UDim2.fromOffset(0, 188), UDim2.new(1, 0, 0, 38), C.item)
clearBtn.MouseButton1Click:Connect(function()
	settings.visited = {}
	save()
	clearBtn.Text = "Cleared!"
	task.delay(1.5, function()
		clearBtn.Text = "Clear visited servers"
	end)
end)

-- ====================== LOGIC ======================
local function notify(text)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "Frozen Hop", Text = text, Duration = 8 })
	end)
end

-- Tìm đảo theo từ khóa trong workspace.Map và workspace._WorldOrigin.Locations.
-- Tên object có thể đổi theo bản cập nhật: nếu không nhận, dùng Dex xem tên thật rồi sửa ô keyword.
local function findEvent()
	local kw = settings.keyword:lower()
	local origin = workspace:FindFirstChild("_WorldOrigin")
	local containers = { workspace:FindFirstChild("Map"), origin and origin:FindFirstChild("Locations") }
	for i = 1, 2 do
		local c = containers[i]
		if c then
			for _, v in ipairs(c:GetChildren()) do
				if v.Name:lower():find(kw, 1, true) then
					return v.Name
				end
			end
		end
	end
	local beasts = workspace:FindFirstChild("SeaBeasts")
	if beasts then
		for _, v in ipairs(beasts:GetChildren()) do
			if v.Name:lower():find("leviathan", 1, true) then
				return "Leviathan"
			end
		end
	end
	return nil
end

-- Lấy server công khai còn chỗ, chưa hop gần đây
local function getServer()
	local cursor = ""
	for _ = 1, 5 do
		local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
		if cursor ~= "" then
			url = url .. "&cursor=" .. cursor
		end
		local ok, res = pcall(function()
			return HttpService:JSONDecode(game:HttpGet(url))
		end)
		if ok and res and res.data then
			local candidates = {}
			for _, s in ipairs(res.data) do
				if s.id ~= game.JobId and not settings.visited[s.id] and s.playing < s.maxPlayers - 1 then
					table.insert(candidates, s.id)
				end
			end
			if #candidates > 0 then
				return candidates[math.random(#candidates)]
			end
			if not res.nextPageCursor then
				break
			end
			cursor = res.nextPageCursor
		else
			task.wait(2)
		end
	end
	return nil
end

local hopping = false
local hop
hop = function()
	if hopping then
		return
	end
	hopping = true
	task.spawn(function()
		local id
		for attempt = 1, 5 do
			setStatus(("Searching server... (%d/5)"):format(attempt), C.sub)
			id = getServer()
			if id then
				break
			end
			task.wait(3)
		end
		if not id then
			hopping = false
			setStatus("Could not get server list. Press Hop Now to retry.", C.bad)
			return
		end
		settings.visited[id] = os.time()
		save()
		setStatus("Teleporting to a new server...", C.accent)
		TeleportService:TeleportToPlaceInstance(game.PlaceId, id, LocalPlayer)
		task.wait(15) -- nếu còn ở đây nghĩa là teleport chưa thành công
		hopping = false
		if settings.autoHop then
			hop()
		end
	end)
end

TeleportService.TeleportInitFailed:Connect(function()
	hopping = false
	if settings.autoHop then
		task.wait(2)
		hop()
	end
end)

local function checkAndHop()
	if NOT_SEA3[game.PlaceId] then
		setStatus("You are not in Sea 3. Go to Sea 3 first.", C.bad)
		return
	end
	local found = findEvent()
	if found then
		settings.autoHop = false
		save()
		setSwitch(false)
		setStatus("FOUND: " .. found .. " - hopping stopped!", C.ok)
		notify("Found: " .. found)
		return
	end
	setStatus("Not found in this server.", C.sub)
	hop()
end

sw.MouseButton1Click:Connect(function()
	settings.autoHop = not settings.autoHop
	save()
	setSwitch(settings.autoHop)
	if settings.autoHop then
		task.spawn(checkAndHop)
	else
		setStatus("Auto hop is off.", C.sub)
	end
end)

hopOnceBtn.MouseButton1Click:Connect(function()
	task.spawn(checkAndHop)
end)

-- tự chạy lại script sau khi teleport (cần SCRIPT_URL)
local queue = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
if queue and SCRIPT_URL ~= "" then
	queue(('task.wait(3) loadstring(game:HttpGet("%s"))()'):format(SCRIPT_URL))
end

-- khởi động
setSwitch(settings.autoHop)
setStatus(settings.autoHop and "Auto hop is on. Waiting for map..." or "Idle", C.sub)
task.spawn(function()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	if settings.autoHop then
		task.wait(settings.delay)
		if settings.autoHop and gui.Parent then
			checkAndHop()
		end
	end
end)
