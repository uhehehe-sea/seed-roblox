# SEED — Roblox (Rojo)

SEED: A Different Sense of Life 로블록스 버전. 결정 문서는 `docs/`.

## 구조

```
default.project.json      Rojo 프로젝트
src/shared/Config.luau    단계·전환 조건·리모트 이름 → ReplicatedStorage.Shared
src/server/               서버 (성장 상태 정본)   → ServerScriptService.Server
src/client/               클라이언트              → StarterPlayerScripts.Client
docs/                     확정 결정문
```

## 윈도우 노트북 세팅 (처음 한 번)

1. **Rokit 설치** (Rojo 같은 도구 버전 관리자) — https://github.com/rojo-rbx/rokit 의 안내대로 설치
2. 저장소 폴더에서 PowerShell:
   ```
   rokit init
   rokit add rojo-rbx/rojo
   ```
3. **Studio 플러그인 설치**: `rojo plugin install`
4. Studio에서 새 Baseplate 열기

## 매번 작업할 때

1. 저장소 폴더에서 `rojo serve`
2. Studio → 플러그인 탭 → Rojo → **Connect**
3. `src/` 파일을 고치면 Studio에 바로 반영됨

## Studio에서 손으로 정하는 것 (스크립트로 안 바꿈)

- `Lighting.LightingStyle` = **Realistic**
- `Lighting.PrioritizeLightingQuality` = 켬
- 기기별 라이팅 조정은 엔진에 맡김 (비주얼방향 확정본 5절)

## 첫 확인

플레이 → 출력 창에 `[SEED] 나 → Fungus`가 찍히면 연결 성공.
