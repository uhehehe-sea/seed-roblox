--!strict
-- SEED 클라이언트 (M0): 렌더러·카메라·입력 부트스트랩.
-- 서버의 단계 변경을 받아 표시한다. (내 씨앗 창 UI는 M4)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local SoilRenderer = require(script.Parent.SoilRenderer)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local stageChanged = remotes:WaitForChild(Config.Remotes.StageChanged) :: RemoteEvent
local steerInput = remotes:WaitForChild(Config.Remotes.SteerInput) :: RemoteEvent
local gridDelta = remotes:WaitForChild(Config.Remotes.GridDelta) :: RemoteEvent

SoilRenderer.init()

-- 카메라: 플롯 상공 탑다운 + 약간의 틸트 (남쪽에서 비스듬히 내려다봄)
local camera = Workspace.CurrentCamera
if camera then
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 58, 26), Vector3.new(0, 0, 0))
end

stageChanged.OnClientEvent:Connect(function(userId: number, stage: string)
	local who = if userId == Players.LocalPlayer.UserId then "나" else tostring(userId)
	print(`[SEED] {who} → {stage}`)
end)

gridDelta.OnClientEvent:Connect(function(payload: any)
	SoilRenderer.applyDelta(payload)
end)

-- PC 조향: WASD/방향키. 그리드 y가 작을수록 북쪽(화면 위)이다.
local KEY_DIRS: { [Enum.KeyCode]: { number } } = {
	[Enum.KeyCode.W] = { 0, -1 },
	[Enum.KeyCode.Up] = { 0, -1 },
	[Enum.KeyCode.S] = { 0, 1 },
	[Enum.KeyCode.Down] = { 0, 1 },
	[Enum.KeyCode.A] = { -1, 0 },
	[Enum.KeyCode.Left] = { -1, 0 },
	[Enum.KeyCode.D] = { 1, 0 },
	[Enum.KeyCode.Right] = { 1, 0 },
}

local function steer(dx: number, dy: number)
	steerInput:FireServer(dx, dy)
end

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end
	local dir = KEY_DIRS[input.KeyCode]
	if dir then
		steer(dir[1], dir[2])
	end
end)

-- 모바일: 스와이프 조향 (방향 버튼 UI는 M0에 넣지 않음)
UserInputService.TouchSwipe:Connect(function(direction: Enum.SwipeDirection)
	if direction == Enum.SwipeDirection.Up then
		steer(0, -1)
	elseif direction == Enum.SwipeDirection.Down then
		steer(0, 1)
	elseif direction == Enum.SwipeDirection.Left then
		steer(-1, 0)
	elseif direction == Enum.SwipeDirection.Right then
		steer(1, 0)
	end
end)

-- hello: 서버에 전체 상태 요청 (서버가 (0, 0)을 동기화 요청으로 처리)
steerInput:FireServer(0, 0)

print("[SEED] 클라이언트 시작 — 조향: WASD/방향키, 모바일: 스와이프")
