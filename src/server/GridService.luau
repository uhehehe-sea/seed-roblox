--!strict
-- GridService: M0 뿌리 확장 그리드의 서버 정본.
-- 싱글 플레이어, 자기 플롯 1개의 32×32 단층 그리드(1,024셀).
-- 이동·루프 판정·당분 계산은 전부 서버에서 한다. 클라이언트는 조향 입력·렌더링만 한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GridMath = require(ReplicatedStorage.Shared.GridMath)

local CellState = GridMath.CellState

local GridService = {}

local SIZE = Config.GRID_SIZE

local cells: { [number]: number } = {}
local tailSet: { [number]: boolean } = {}
local tailCount = 0
local headX = 0
local headY = 0
local dirX = 0
local dirY = -1 -- 시작 방향: 위(북쪽)
local sugar = Config.START_SUGAR
local territoryCount = 0
local owner: Player? = nil
local startTime = 0
local firstLoopDone = false
local running = false

local gridDelta: RemoteEvent? = nil
local onFirstLoop: ((elapsed: number) -> ())? = nil

function GridService.getOwner(): Player?
	return owner
end

local function resetGrid()
	for i = 1, SIZE * SIZE do
		cells[i] = CellState.Empty
	end
	tailSet = {}
	tailCount = 0
	-- 시작 영토: 중앙 3×3
	local half = math.floor(Config.START_TERRITORY_SIZE / 2)
	local c = math.floor(SIZE / 2) -- 16
	for gx = c - half, c + half do
		for gy = c - half, c + half do
			cells[GridMath.index(gx, gy, SIZE)] = CellState.Claimed
		end
	end
	territoryCount = Config.START_TERRITORY_SIZE * Config.START_TERRITORY_SIZE
	headX = c
	headY = c
	dirX = 0
	dirY = -1
	sugar = Config.START_SUGAR
	firstLoopDone = false
	startTime = os.clock()
end

local function buildPayload(changed: { [number]: number }, full: boolean): GridMath.GridDeltaPayload
	local list: { { number } } = {}
	for idx, state in changed do
		table.insert(list, { idx, state })
	end
	return {
		full = full,
		cells = list,
		head = GridMath.index(headX, headY, SIZE),
		sugar = sugar,
		territory = territoryCount,
	}
end

local function sendFullState(player: Player)
	local changed: { [number]: number } = {}
	for i = 1, SIZE * SIZE do
		changed[i] = cells[i]
	end
	local gd = gridDelta
	if gd then
		gd:FireClient(player, buildPayload(changed, true))
	end
end

-- 루프 닫기: 꼬리 셀 전부 영토로 + Flood Fill로 둘러싸인 빈 셀 전부 영토로.
-- changed에 바뀐 셀을 모아 호출자가 델타로 보낸다.
local function closeLoop(changed: { [number]: number })
	for idx, _ in tailSet do
		cells[idx] = CellState.Claimed
		changed[idx] = CellState.Claimed
	end
	territoryCount += tailCount
	tailSet = {}
	tailCount = 0

	local enclosed = GridMath.findEnclosed(cells, SIZE)
	for _, idx in ipairs(enclosed) do
		cells[idx] = CellState.Claimed
		changed[idx] = CellState.Claimed
	end
	territoryCount += #enclosed

	if not firstLoopDone then
		firstLoopDone = true
		local elapsed = os.clock() - startTime
		local verdict = if elapsed <= Config.FIRST_LOOP_TARGET_SEC then "달성" else "초과"
		print(
			`[SEED] 첫 루프 완료! 경과 {string.format("%.1f", elapsed)}초 (목표 {Config.FIRST_LOOP_TARGET_SEC}초 이내: {verdict}) — 영토 {territoryCount}셀`
		)
		local cb = onFirstLoop
		if cb then
			cb(elapsed)
		end
	else
		print(`[SEED] 루프 닫힘 — 영토 {territoryCount}셀`)
	end
end

-- 이동 틱 1회. 반환: (바뀐 셀 목록, 머리가 움직였는지)
local function step(): ({ [number]: number }, boolean)
	local changed: { [number]: number } = {}
	local nx = headX + dirX
	local ny = headY + dirY
	if not GridMath.inBounds(nx, ny, SIZE) then
		return changed, false -- 경계: 이동 안 함
	end
	local nidx = GridMath.index(nx, ny, SIZE)
	local state = cells[nidx]
	if state == CellState.Claimed then
		if tailCount > 0 then
			closeLoop(changed)
		end
		headX, headY = nx, ny
		return changed, true
	elseif state == CellState.Empty then
		if sugar < Config.TAIL_SUGAR_PER_CELL then
			return changed, false -- 당분 부족: 꼬리 못 뻗음
		end
		sugar -= Config.TAIL_SUGAR_PER_CELL
		cells[nidx] = CellState.Tail
		tailSet[nidx] = true
		tailCount += 1
		changed[nidx] = CellState.Tail
		headX, headY = nx, ny
		return changed, true
	elseif state == CellState.Tail then
		-- 자기 꼬리 위는 지나갈 수 있다 (되돌아가는 길). 상태 변화 없음.
		headX, headY = nx, ny
		return changed, true
	end
	return changed, false
end

local function onSteer(player: Player, dx: any, dy: any)
	if player ~= owner then
		return
	end
	if typeof(dx) ~= "number" or typeof(dy) ~= "number" then
		return
	end
	-- (0, 0)은 동기화 요청 (클라이언트 시작 시 hello)
	if dx == 0 and dy == 0 then
		sendFullState(player)
		return
	end
	-- 4방향 단위 벡터만 허용
	local ok = (dx == 1 and dy == 0)
		or (dx == -1 and dy == 0)
		or (dx == 0 and dy == 1)
		or (dx == 0 and dy == -1)
	if not ok then
		return
	end
	-- 180도 즉시 역방향 전환 금지.
	-- 단, 뒤 셀이 꼬리면 되돌아가기 허용 (당분 고갈 시 소프트락 방지).
	if dx == -dirX and dy == -dirY then
		local bx, by = headX - dirX, headY - dirY
		if not GridMath.inBounds(bx, by, SIZE) then
			return
		end
		if cells[GridMath.index(bx, by, SIZE)] ~= CellState.Tail then
			return
		end
	end
	dirX, dirY = dx, dy
end

local function runLoop()
	-- 유지비 주기: MOVE_INTERVAL 틱 몇 번마다 1초인지 계산 (0.2초 → 5틱)
	local upkeepEvery = math.max(1, math.floor(1 / Config.MOVE_INTERVAL + 0.5))
	local tick = 0
	while running do
		task.wait(Config.MOVE_INTERVAL)
		if not owner then
			continue
		end
		tick += 1
		local changed, moved = step()
		local isUpkeepTick = tick % upkeepEvery == 0
		if isUpkeepTick then
			local cost = territoryCount * Config.UPKEEP_PER_CELL_PER_SEC
			if cost > 0 and sugar > 0 then
				sugar = math.max(0, sugar - cost)
			end
		end
		-- 머리 이동·셀 변경·유지비 중 하나라도 있으면 델타 전송 (빈 틱은 조용히)
		if moved or next(changed) ~= nil or isUpkeepTick then
			local gd = gridDelta
			if gd then
				gd:FireAllClients(buildPayload(changed, false))
			end
		end
	end
end

function GridService.init(remotesFolder: Folder, firstLoopCallback: (elapsed: number) -> ())
	local si = remotesFolder:WaitForChild(Config.Remotes.SteerInput) :: RemoteEvent
	local gd = remotesFolder:WaitForChild(Config.Remotes.GridDelta) :: RemoteEvent
	gridDelta = gd
	onFirstLoop = firstLoopCallback
	si.OnServerEvent:Connect(onSteer)

	Players.PlayerAdded:Connect(function(player: Player)
		if owner then
			print(`[SEED] M0는 싱글 전용입니다. {player.Name}님은 관전만 가능합니다.`)
			return
		end
		owner = player
		resetGrid()
		print("[SEED] GridService 시작 — 32×32 그리드, 시작 당분 100")
		-- 클라이언트 스크립트 로딩 대기 후 전체 상태 전송
		-- (클라이언트 hello 핸드셰이크와 이중 보장)
		task.delay(2, function()
			if owner == player then
				sendFullState(player)
			end
		end)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		if owner == player then
			owner = nil
		end
	end)

	resetGrid()
	running = true
	task.spawn(runLoop)
end

return GridService
