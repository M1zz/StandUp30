# 다리힘 (StandUp30)

30초 의자 일어서기 횟수를 카메라로 자동으로 세고, 월별 변화를 가족과 공유하는 iOS 앱 MVP.

## 실행

1. `StandUp30.xcodeproj` 열기 (Xcode 16 이상, Swift 6 언어 모드)
2. Target → Signing & Capabilities → Team 선택
3. **실기기**에서 실행 (iOS 18+, 시뮬레이터는 카메라 없음)

## 동작 흐름

1. 측정 시작 → 카메라 켜짐 → "의자에 앉아 팔짱을 껴 주세요" 음성 안내
2. 앉은 자세가 1.5초 유지되면 자동으로 "셋, 둘, 하나, 시작"
   (자동 시작이 안 되면 "바로 시작" 버튼)
3. 30초 동안 완전히 일어설 때마다 "하나, 둘, 셋…" 음성 카운트
4. 30초가 끝날 때 절반 넘게 일어나 있으면 그 한 번도 인정 (표준 검사 규칙)
5. 끝나면 결과 음성 안내, SwiftData에 저장
6. 기록 화면: 추이 차트, 가족 공유(텍스트 ShareLink)

## 구조

| 파일 | 역할 |
|---|---|
| `Measurement/ChairStandCounter.swift` | 판정 상태 머신 (히스테리시스 + EMA) + 종료 규칙. 순수 로직 |
| `Measurement/LegAngleEstimator.swift` | 무릎 각도(엉덩이-무릎-발목), 발목이 안 보이면 엉덩이 각도로 대체. 순수 로직 |
| `Measurement/PoseFrame.swift` | 한 프레임의 관절 · 신뢰도 · 다리 각도, FPS 계산. 순수 데이터 (Vision 을 모름) |
| `Measurement/SessionTrace.swift` | 한 번의 측정을 숫자로 남긴 기록과, 그것을 다시 세어 보는 `TraceReplay` |
| `Measurement/CameraController.swift` | 전면 카메라 + `VNDetectHumanBodyPoseRequest` (기기 안에서 처리). Vision 을 아는 유일한 곳 |
| `Measurement/MeasurementSession.swift` | 대기 → 카운트다운 → 측정 → 종료 흐름 |
| `Measurement/SpeechCoach.swift` · `KoreanNumber.swift` | 음성 안내(무음 모드에서도 재생), 한국어는 하나 · 둘 · 셋 |
| `Debug/` | 디버그 빌드에만 들어가는 측정 값 표시(HUD)와 트레이스 기록기 |
| `Model/` | SwiftData 기록, 가족 공유 텍스트 |
| `Views/` | 홈, 측정, 기록, 측정 방법 안내 |
| `StandUp30Tests/` | 단위 테스트와 트레이스 재생 테스트 |

## 테스트

```
xcodebuild -project StandUp30.xcodeproj -scheme StandUp30 \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

`ChairStandCounter` · `LegAngleEstimator` · `KoreanNumber` · `FamilyReport` · `TraceReplay` 를 다룬다.

## 실제 사람으로 검증하기 (디버그 빌드)

디버그 빌드로 측정하면 화면 위에 측정 값이 뜬다: 지금 각도와 어느 관절로 쟀는지, 보정된 각도, 자세, 횟수, FPS(20 아래면 빨간색), 관절별 신뢰도. 무당벌레 버튼으로 끈다.

측정마다 트레이스가 `Documents/Traces/trace-날짜-시각.json` 으로 저장된다. 영상도 관절 위치도 없고, 프레임마다 시각 · 다리 각도 · 관절 신뢰도만 들어 있다.

1. 옆에서 사람이 횟수를 센다.
2. 결과 화면 아래에서 **사람이 센 횟수**를 넣는다 (앱과 같으면 "앱과 같아요").
3. "기록 파일 보내기" 로 맥에 보내거나, 파일 앱 ▸ 나의 iPhone ▸ 다리힘 ▸ Traces 에서 꺼낸다.
4. 파일을 `StandUp30Tests/Traces/` 에 넣는다. 이름은 `p01-01.json` 처럼 사람 번호와 회차로 (이름 · 나이는 적지 않는다).
5. 테스트를 돌린다. `replayMatchesHumanCount` 가 그 파일을 지금의 판정 로직으로 다시 세어 사람이 센 횟수와 같은지 본다.
6. 결과를 `VALIDATION.md` 표에 한 줄 적는다.

틀리게 센 측정은 그대로 회귀 테스트가 된다. 임계값을 고쳐 그 테스트를 통과시키되, 다른 트레이스가 깨지지 않아야 한다.

## 튜닝 포인트

`ChairStandCounter`
- `standThreshold = 155°`: 이 각도 이상이면 일어선 것으로 판정
- `sitThreshold = 115°`: 이 각도 이하면 앉은 것으로 판정
- `smoothing = 0.5`: 값이 클수록 반응이 빠르고 노이즈에 민감
- 종료 규칙의 "절반": 두 임계값의 가운데(135°)보다 펴져 있으면 인정

무릎이 끝까지 안 펴지는 분이 많으면 `standThreshold`를 낮춰야 한다. 감으로 고치지 말고 트레이스로 확인한다.

## Phase 0 에서 바뀐 것

- Swift 6 언어 모드로 전환, 경고 없이 빌드
- 판정 로직에서 Vision · AVFoundation 을 떼어 냄 (카메라 없이 테스트 가능)
- 종료 시점 규칙 추가
- 단위 테스트 타겟, 트레이스 재생 테스트
- 디버그 측정 값 표시, 트레이스 기록 (디버그 빌드만. 파일 앱 공개도 디버그 빌드만)
- 가족 공유 글의 날짜가 "3. 1." 로 나오던 것을 "3월 1일" 로 고침

## 아직 확인 안 된 것

- **실기기 측정은 개발자 한 명이 직접 세어 보고 잘 되는 것을 확인했다.** 기록으로 남은 트레이스는 아직 없고, 어르신으로는 확인하지 않았다.
- **임계값(155° / 115° / 0.5)은 여러 사람의 기록으로 검증된 적이 없다.** 테스트 묶음에 든 트레이스는 `synthetic-13reps.json` 하나이고, 이름대로 만들어 낸 신호다.
- iPhone 12 급 기기에서 20 FPS 가 나오는지 재지 않았다.
- 종료 규칙의 "절반" 기준(135°)은 임계값에서 계산한 값이다. 사람이 판정한 것과 맞는지 트레이스로 봐야 한다.

Phase 0 통과 조건 중 남은 것: 3명 이상에게서 트레이스 10개 이상, 앱 횟수와 사람이 센 횟수가 95% 이상 일치. 이게 채워지기 전에는 Phase 1 을 시작하지 않는다.

## 아직 안 넣은 것

- 화면 없이 되는 설치 안내, 음성 명령 (Phase 1)
- 접근성 점검 (Phase 2)
- CloudKit 가족 공유, 측정 알림 (Phase 3). 지금은 텍스트 공유만
- 워치 앱 (Phase 5)

## 스토어 그림 다시 만들기

1. 디버그 빌드 뒤 `scripts/take_screenshots.sh <시뮬레이터 UDID> <StandUp30.app 경로> [언어]` → `docs/screenshots/raw/` (영어는 `raw/en/`)
   (`-ScreenshotScene home|measure|result|history|guide` 로 꾸민 화면을 띄운다. 디버그 빌드에만 있다)
2. `python3 scripts/make_marketing_screenshots.py [언어]` → `docs/screenshots/marketing/<언어>/`
3. `python3 scripts/make_creative_assets.py [언어 ...]` → `docs/screenshots/creative/<언어>/`

## 언어

한국어(원본) · 영어. 영어 앱 이름은 StandUp30 이다. 화면 글은 `StandUp30/Localizable.xcstrings`, 앱 이름과 카메라 권한 문구는 `InfoPlist.xcstrings`.
말로 세는 소리와 음성 안내도 앱 언어를 따른다(`App/AppLanguage.swift`). 단위 시험은 한국어 문구를 보므로 스킴의 시험 언어가 한국어로 고정돼 있다.

소개 · 도움말 · 개인정보 처리방침은 `docs/*.html`(영어는 `docs/en/`)이고 GitHub Pages(main 의 `docs/`)가 https://m1zz.github.io/StandUp30/ 로 보여 준다.
