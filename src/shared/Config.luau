--!strict
-- SEED 공용 설정 (구조정정2 확정본 기준, 2026-11-28)

local Config = {}

-- 단계: 균류 튜토리얼(공통) → 씨앗 → 나무 성장 단계
Config.Stages = {
	"Fungus", -- 균류 튜토리얼 (모든 플레이어 공통 시작)
	"Seed",
	"Sprout",
	"Sapling",
	"Tree",
}

-- 균류 → 씨앗 전환 조건: 균사 네트워크 노드 수 (값은 플레이테스트로 조정)
Config.FungusNodesToSeed = 10

-- 원격 이벤트 이름 (ReplicatedStorage/Remotes 아래에 서버가 생성)
Config.Remotes = {
	ReportMinigame = "ReportMinigame", -- 클라 → 서버: 미니게임 결과 보고
	StageChanged = "StageChanged", -- 서버 → 전체: 성장 단계 변경 (숲 타워 반영)
	SteerInput = "SteerInput", -- 클라 → 서버: 조향 입력 (M0)
	GridDelta = "GridDelta", -- 서버 → 클라: 변경된 셀 + 당분·영토 (M0)
}

-- M0: 뿌리 확장 그리드 (MVP 스펙 수치. 전부 Shared/Config 초기값이며 M4에서 튜닝)
Config.GRID_SIZE = 32 -- 단층 그리드 한 변 셀 수 (32×32 = 1,024셀)
Config.CELL_STUDS = 2 -- 셀 1칸 크기 (studs). 플롯 한 변 = 32 × 2 = 64 studs
Config.PLOT_STUDS = 64 -- 플롯 한 변 크기 (studs)
Config.MOVE_INTERVAL = 0.2 -- 이동 틱 간격 (초). 0.2초에 1셀 = 초당 5셀
Config.CELLS_PER_SECOND = 5 -- 머리 자동 전진 속도 (1 / MOVE_INTERVAL과 일치해야 함)
Config.TAIL_SUGAR_PER_CELL = 0.5 -- 꼬리 1칸 확장 비용 (당분)
Config.UPKEEP_PER_CELL_PER_SEC = 0.015 -- 영토 1셀당 초당 유지비 (당분)
Config.START_SUGAR = 100 -- 시작 당분
Config.START_TERRITORY_SIZE = 3 -- 시작 영토 한 변 (3×3, 중앙)
Config.FIRST_LOOP_TARGET_SEC = 30 -- 첫 루프 목표 시간 (초)

return Config
