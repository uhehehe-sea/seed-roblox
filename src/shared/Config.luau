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
}

return Config
