--!strict
-- GridMath: 그리드 수학 유틸 (서버·클라이언트 공용).
-- 셀 인덱스 변환, 그리드↔월드 좌표 변환, 루프 닫힘 판정용 Flood Fill.

local GridMath = {}

GridMath.CellState = {
	Empty = 0, -- 빈 흙 (미점령)
	Claimed = 1, -- 내 영토 (확정)
	Tail = 2, -- 꼬리 (미확정)
}

export type GridDeltaPayload = {
	full: boolean, -- true면 전체 그리드, false면 변경된 셀만
	cells: { { number } }, -- {셀 인덱스, 상태} 쌍의 배열
	head: number, -- 머리 셀 인덱스
	sugar: number, -- 현재 당분
	territory: number, -- 영토 셀 수
}

-- (x, y) 셀 좌표(1-based) → 선형 인덱스(1-based)
function GridMath.index(x: number, y: number, size: number): number
	return (y - 1) * size + x
end

-- 선형 인덱스 → (x, y) 셀 좌표(1-based)
function GridMath.coords(index: number, size: number): (number, number)
	local y = math.floor((index - 1) / size) + 1
	local x = index - (y - 1) * size
	return x, y
end

function GridMath.inBounds(x: number, y: number, size: number): boolean
	return x >= 1 and x <= size and y >= 1 and y <= size
end

-- 셀 중심의 월드 좌표. 플롯은 원점(0, 0, 0) 중심, x = 동, z = 남.
-- 그리드 y가 작을수록 북쪽(-z), 클수록 남쪽(+z)이다.
function GridMath.cellCenter(gx: number, gy: number, size: number, cellStuds: number): Vector3
	local half = (size + 1) / 2
	return Vector3.new((gx - half) * cellStuds, 0, (gy - half) * cellStuds)
end

-- claimed/tail을 벽으로 보고 그리드 바깥(경계)에서 Flood Fill한다.
-- 바깥에서 닿지 않은 빈 셀 = 루프로 둘러싸인 내부 셀. 그 인덱스 목록을 반환한다.
-- cells: {[인덱스]: 상태} (상태는 CellState 값)
function GridMath.findEnclosed(cells: { [number]: number }, size: number): { number }
	local visited = {} :: { [number]: boolean }
	local queue = {} :: { number }
	local head = 1

	local function trySeed(idx: number)
		if cells[idx] == GridMath.CellState.Empty and not visited[idx] then
			visited[idx] = true
			table.insert(queue, idx)
		end
	end

	-- 경계 4변의 빈 셀에서 시작 (윗·아랫 행 + 좌·우 열)
	for x = 1, size do
		trySeed(GridMath.index(x, 1, size))
		trySeed(GridMath.index(x, size, size))
	end
	for y = 2, size - 1 do
		trySeed(GridMath.index(1, y, size))
		trySeed(GridMath.index(size, y, size))
	end

	local dirs = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	while head <= #queue do
		local idx = queue[head]
		head += 1
		local cx, cy = GridMath.coords(idx, size)
		for _, d in ipairs(dirs) do
			local nx, ny = cx + d[1], cy + d[2]
			if GridMath.inBounds(nx, ny, size) then
				local nidx = GridMath.index(nx, ny, size)
				if cells[nidx] == GridMath.CellState.Empty and not visited[nidx] then
					visited[nidx] = true
					table.insert(queue, nidx)
				end
			end
		end
	end

	local enclosed = {} :: { number }
	for i = 1, size * size do
		if cells[i] == GridMath.CellState.Empty and not visited[i] then
			table.insert(enclosed, i)
		end
	end
	return enclosed
end

return GridMath
