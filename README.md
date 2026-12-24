# 다리힘 (StandUp30)

30초 의자 일어서기 횟수를 카메라로 자동으로 세고, 월별 변화를 가족과 공유하는 iOS 앱 MVP.

## 실행

1. `StandUp30.xcodeproj` 열기 (Xcode 16 이상)
2. Target → Signing & Capabilities → Team 선택
3. **실기기**에서 실행 (iOS 18+, 시뮬레이터는 카메라 없음)

## 동작 흐름

1. 측정 시작 → 카메라 켜짐 → "의자에 앉아 팔짱을 껴 주세요" 음성 안내
2. 앉은 자세가 1.5초 유지되면 자동으로 "셋, 둘, 하나, 시작"
   (자동 시작이 안 되면 "바로 시작" 버튼)
3. 30초 동안 완전히 일어설 때마다 "하나, 둘, 셋…" 음성 카운트
4. 끝나면 결과 음성 안내, SwiftData에 저장
5. 기록 화면: 추이 차트, 가족 공유(텍스트 ShareLink)

## 구조

| 파일 | 역할 |
|---|---|
| `Measurement/ChairStandCounter.swift` | 판정 상태 머신 (히스테리시스 + EMA). 순수 로직 |
| `Measurement/LegAngleEstimator.swift` | 무릎 각도(엉덩이-무릎-발목), 발목이 안 보이면 엉덩이 각도로 대체 |
| `Measurement/PoseFrame.swift` | Vision 결과를 앱 모델로 변환 |
| `Measurement/CameraController.swift` | 전면 카메라 + `VNDetectHumanBodyPoseRequest` (기기 안에서 처리) |
| `Measurement/MeasurementSession.swift` | 대기 → 카운트다운 → 측정 → 종료 흐름 |
| `Measurement/SpeechCoach.swift` | 한국어 음성 안내, 무음 모드에서도 재생 |
| `Model/` | SwiftData 기록, 가족 공유 텍스트 |
| `Views/` | 홈, 측정, 기록, 측정 방법 안내 |

## 튜닝 포인트

`ChairStandCounter`
- `standThreshold = 155°`: 이 각도 이상이면 일어선 것으로 판정
- `sitThreshold = 115°`: 이 각도 이하면 앉은 것으로 판정
- `smoothing = 0.5`: 값이 클수록 반응이 빠르고 노이즈에 민감

실제 어르신 영상으로 사람이 센 횟수와 비교하면서 조정하세요. 무릎이 끝까지 안 펴지는 분이 많으면 `standThreshold`를 낮춰야 합니다.

## 아직 안 넣은 것

- 음성 명령 시작 (대신 앉으면 자동 시작)
- 워치 앱
- CloudKit 가족 공유 (지금은 텍스트 공유만)
- 표준 검사 규칙 중 "종료 시점에 절반 이상 일어났으면 1회 인정"
- 측정 리마인더 알림
- 단위 테스트 타겟 (`ChairStandCounter`는 순수 struct라 바로 붙일 수 있음)
