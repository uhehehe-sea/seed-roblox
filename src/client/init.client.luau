--!strict
-- SEED 클라이언트: 서버의 단계 변경을 받아 표시만 한다. (내 씨앗 창 UI는 다음 작업)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local stageChanged = remotes:WaitForChild(Config.Remotes.StageChanged) :: RemoteEvent

stageChanged.OnClientEvent:Connect(function(userId: number, stage: string)
	local who = if userId == Players.LocalPlayer.UserId then "나" else tostring(userId)
	print(`[SEED] {who} → {stage}`)
end)
