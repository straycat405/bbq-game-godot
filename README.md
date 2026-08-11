# 고기굽기 (Godot)

브라우저 게임 **고기굽기**를 Godot 4.7.1로 재구현하는 프로젝트입니다. 현재는 고기 한 점을 올리고, 뒤집고, 구워, 접시에 담아 점수를 받는 수직 슬라이스를 플레이할 수 있습니다.

## 실행

1. [Godot Engine 4.7.1](https://godotengine.org/)에서 이 폴더의 `project.godot`을 가져옵니다.
2. 프로젝트를 연 뒤 `F6`이 아닌 `F5`를 눌러 메인 씬을 실행합니다.

명령행에서는 다음처럼 프로젝트 로드와 실행을 확인할 수 있습니다.

```powershell
godot --headless --path . --editor --quit
godot --path .
```

## 현재 조작법

1. `게임 시작`을 누릅니다.
2. 트레이의 고기를 **우클릭**해 불판에 올립니다.
3. 불판의 고기를 **좌클릭**해 뒤집습니다.
4. 양면을 구운 뒤 **우클릭**해 접시에 담습니다.

현재 단계는 보통 불 한 점 연습 모드입니다. 60초 타이머, 여러 고기, 콤보와 모바일 조작은 후속 단계에서 추가합니다.

## 자동 테스트

Godot 실행 파일이 PATH에 등록되어 있다면 다음 명령으로 판정 경계, 점수 하한, `delta` 누적과 A/B면 독립성을 확인할 수 있습니다.

```powershell
godot --headless --path . --script tests/test_game_rules.gd
godot --headless --path . --script tests/test_vertical_slice.gd
```

## 화면 기준

- 기준 뷰포트: `1280 × 720`
- 스트레치: `canvas_items`, 종횡비 정책 `expand`
- 렌더러: 웹 내보내기 호환성을 위한 GL Compatibility
- 글꼴: 현재 Godot 기본 글꼴의 한글 폴백을 사용하며, 최종 폰트는 UI 정리 단계에서 로컬 에셋으로 포함합니다.

현재 단계 1 화면은 `1280 × 720` 가로 환경을 기준으로 한 기본 골격입니다. 좁은 가로 창에서는 일부 보조 문구만 숨기며, 세로 모바일 보드 재배치와 터치 영역 최적화는 `WORK_PLAN.md`의 단계 5에서 구현합니다.

## 폴더

```text
assets/       이미지, 오디오, 폰트
scenes/       게임 씬과 UI 씬
scripts/      GDScript
tests/        규칙 및 회귀 테스트
docs/         원본 동작 기준과 개발 문서
WORK_PLAN.md  단계별 작업 기준 문서
```

원본 웹 프로젝트는 참고 자료이며 직접 수정하지 않습니다. 사용 이미지의 출처와 기준 파일은 `WORK_PLAN.md`에 기록되어 있습니다.
