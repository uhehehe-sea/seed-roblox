--!strict
-- SoilRenderer: M0 플롯 렌더링 (클라이언트).
-- 서버에서 오는 델타 셀만 받아 Part 색상을 갱신한다. 전체 그리드 재전송 없음.
-- 플롯은 원점(0, 0, 0) 중심 64×64 studs, 셀 1칸 = 2 studs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GridMath = require(ReplicatedStorage.Shared.GridMath)

local CellState = GridMath.CellState

local SoilRenderer = {}

local SIZE = Config.GRID_SIZE
local CELL = Config.CELL_STUDS

local COLORS: { [number]: Color3 } = {
	[CellState.Empty] = Color3.fromRGB(107, 74, 47), -- 흙 (미점령)
	[CellState.Claimed] = Color3.fromRGB(86, 170, 60), -- 내 영토 (확정)
	[CellState.Tail] = Color3.fromRGB(190, 220, 60), -- 꼬리 (미확정)
}
local HEAD_COLOR = Color3.fromRGB(255, 210, 60) -- 머리

local cellParts: { [number]: BasePart } = {}
local baseStates: { [number]: number } = {}
local headIndex: number? = nil
local sugarLabel: TextLabel? = nil
local territoryLabel: TextLabel? = nil
local statusLabel: TextLabel? = nil
local built = false

local function colorFor(index: number): Color3
	if headIndex == index then
		return HEAD_COLOR
	end
	return COLORS[baseStates[index] or CellState.Empty]
end

local function paint(index: number)
	local part = cellParts[index]
	if part then
		part.Color = colorFor(index)
	end
end

local function makeLabel(parent: Instance, name: string, y: number, text: string): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0, 0)
	label.Position = UDim2.fromOffset(10, y)
	label.Size = UDim2.fromOffset(200, 26)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Text = text
	label.Parent = parent
	return label
end

local function buildGui()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "SEED_HUD"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local frame = Instance.new("Frame")
	frame.Name = "Status"
	frame.AnchorPoint = Vector2.new(0, 0)
	frame.Position = UDim2.fromOffset(12, 12)
	frame.Size = UDim2.fromOffset(220, 96)
	frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	frame.BackgroundTransparency = 0.35
	frame.BorderSizePixel = 0
	frame.Parent = screenGui

	sugarLabel = makeLabel(frame, "Sugar", 8, "당분: --")
	territoryLabel = makeLabel(frame, "Territory", 36, "영토: --셀")
	statusLabel = makeLabel(frame, "Status", 64, "연결 중...")
end

local function buildPlot()
	local folder = Instance.new("Folder")
	folder.Name = "SEED_Plot"
	folder.Parent = workspace

	-- 지상 흙 베이스 (64×64 studs, 윗면 y=0)
	local base = Instance.new("Part")
	base.Name = "SoilBase"
	base.Anchored = true
	base.CanCollide = false
	base.CanQuery = false
	base.CanTouch = false
	base.Size = Vector3.new(Config.PLOT_STUDS, 1, Config.PLOT_STUDS)
	base.Position = Vector3.new(0, -0.5, 0)
	base.Color = Color3.fromRGB(90, 62, 40)
	base.Material = Enum.Material.SmoothPlastic
	base.Parent = folder

	for gy = 1, SIZE do
		for gx = 1, SIZE do
			local idx = GridMath.index(gx, gy, SIZE)
			local pos = GridMath.cellCenter(gx, gy, SIZE, CELL)
			local cell = Instance.new("Part")
			cell.Name = "Cell_" .. tostring(idx)
			cell.Anchored = true
			cell.CanCollide = false
			cell.CanQuery = false
			cell.CanTouch = false
			cell.Size = Vector3.new(CELL - 0.1, 0.2, CELL - 0.1)
			cell.Position = Vector3.new(pos.X, 0.1, pos.Z)
			cell.Color = COLORS[CellState.Empty]
			cell.Material = Enum.Material.SmoothPlastic
			cell.Parent = folder
			cellParts[idx] = cell
			baseStates[idx] = CellState.Empty
		end
	end
end

-- 서버 델타 적용. full=true면 전체 그리드 동기화, false면 변경된 셀만.
function SoilRenderer.applyDelta(payload: GridMath.GridDeltaPayload)
	if not built then
		return
	end
	local oldHead = headIndex
	if payload.full then
		for i = 1, SIZE * SIZE do
			baseStates[i] = CellState.Empty
		end
	end
	for _, pair in ipairs(payload.cells) do
		local idx = pair[1]
		local state = pair[2]
		if idx >= 1 and idx <= SIZE * SIZE then
			baseStates[idx] = state
			paint(idx)
		end
	end
	-- 머리 이동: 새 머리를 먼저 지정한 뒤 이전 머리 셀을 기본 색으로 되돌린다.
	headIndex = payload.head
	if oldHead ~= nil and oldHead ~= payload.head then
		paint(oldHead)
	end
	paint(payload.head)
	-- HUD
	local sugar = sugarLabel
	if sugar then
		sugar.Text = `당분: {string.format("%.1f", payload.sugar)}`
	end
	local territory = territoryLabel
	if territory then
		territory.Text = `영토: {payload.territory}셀`
	end
	local status = statusLabel
	if status then
		status.Text = "WASD/방향키 · 스와이프로 조향"
	end
end

function SoilRenderer.init()
	if built then
		return
	end
	buildPlot()
	buildGui()
	built = true
	print("[SEED] SoilRenderer 준비 — 32×32 플롯 렌더링")
end

return SoilRenderer
