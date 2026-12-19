-- Auto Server Hop tìm Frozen Island (Blox Fruits - Sea 3)
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local PLACE_ID = game.PlaceId
local JOB_ID = game.JobId
local SEA3_PLACE_ID = 7449423635

-- Tự chạy lại script sau mỗi lần teleport (tùy executor có hỗ trợ)
local q = queue_on_teleport or (syn and syn.queue_on_teleport)
if q then
    q([[ task.wait(5) loadstring(game:HttpGet("https://raw.githubusercontent.com/ychiraco2802000-star/qqqqq/refs/heads/main/hop.lua"))() ]])
end

if PLACE_ID ~= SEA3_PLACE_ID then
    warn("Hãy vào Sea 3 trước khi chạy script!")
    return
end

-- Kiểm tra Frozen Island (tên object có thể thay đổi theo bản cập nhật)
local function hasFrozenIsland()
    local map = workspace:FindFirstChild("Map")
    if not map then return false end
    for _, v in ipairs(map:GetChildren()) do
        if v.Name:lower():find("frozen") then
            return true
        end
    end
    return false
end

-- Lấy danh sách server còn chỗ
local visited = {}
local function getServer()
    local cursor = ""
    for _ = 1, 5 do
        local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100%s")
            :format(PLACE_ID, cursor ~= "" and ("&cursor=" .. cursor) or "")
        local ok, res = pcall(function()
            return HttpService:JSONDecode(game:HttpGet(url))
        end)
        if ok and res and res.data then
            for _, s in ipairs(res.data) do
                if s.id ~= JOB_ID and not visited[s.id]
                    and s.playing < s.maxPlayers - 1 then
                    return s.id
                end
            end
            if not res.nextPageCursor then break end
            cursor = res.nextPageCursor
        else
            task.wait(2)
        end
    end
end

local function hop()
    local id = getServer()
    if id then
        visited[id] = true
        TeleportService:TeleportToPlaceInstance(PLACE_ID, id, Players.LocalPlayer)
    else
        warn("Không tìm được server, thử lại sau 5s...")
        task.wait(5)
        hop()
    end
end

-- Chờ map load xong rồi kiểm tra
task.wait(8)
if hasFrozenIsland() then
    warn("✅ Đã tìm thấy Frozen Island! Dừng hop.")
    -- Có thể thêm thông báo / âm thanh tại đây
else
    warn("❌ Không có Frozen Island, đang hop server...")
    hop()
end

TeleportService.TeleportInitFailed:Connect(function()
    task.wait(2)
    hop()
end)
