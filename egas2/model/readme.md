# EGAS v6.0 SysML v2 Architecture Model (SPES 2020 Methodology)

EGAS v6.0 3-Level 모니터링 안전 개념을 **SPES 2020 방법론**에 따라 **OMG SysML v2 (Syside 호환)**로 모델링하고, 핵심 **Safety Mechanism 5종(`SM-01` ~ `SM-05`)**을 **SysML v2 시맨틱 추론(Ontology Reasoning)** 및 **MathWorks System Composer · Simulink/Stateflow 시뮬레이션**으로 검증하기 위한 MBSE 프로젝트입니다.

---

## 1. 프로젝트 목표

1. **EGAS v6.0 기반 SysML v2 모델 유효성 검증**: SPES 2020 4대 관점(RV → FV → LV → TV)을 SysML v2 표준 문법(`:>`, `:>>`, `allocation`, `satisfy`, `#derivation`, `#refinement`, `occurrence`, `exhibit state`)으로 일관되게 구축합니다.
2. **5개 Safety Mechanism의 MathWorks 시뮬레이션 연동**: 전체 시스템이 아닌 End-to-End Safety Mechanism 5종(`SM-01` ~ `SM-05`)을 System Composer 아키텍처와 Simulink/Stateflow 모델로 연동해 고장 주입(Fault Injection) 및 `FDTI + FRTI ≤ FTTI` 정량 검증을 수행합니다.
3. **온톨로지화 및 시맨틱 추론(Reasoning)**: 문자열(`String`) 기반 문서 모델을 배제하고 강타입 참조(`ref part`, `ref`, `ref state`)와 형식 제약(`assert constraint`, `assume`/`require`)을 활용해 SysML v2 Reasoner로 추적성·타이밍·CCF/FFI 무결성을 자동 검증합니다.
4. **엔지니어링 인사이트 공유**: SysML v2 모델링, 온톨로지 추론, Simulink 연동 과정에서의 실전 설계 패턴과 도구 한계를 기술 블로그 시리즈로 정리합니다.

---

## 2. 프로젝트 디렉터리 및 패키지 구조

```text
.
├── 00_Common/
│   ├── EgasArch_Common_Units.sysml                   # 물리 단위(ISQ) 및 PercentQuantity
│   ├── EgasArch_Common_Enums.sysml                   # ASIL, MonitoringLevel, MechanismKind 등 (OperatingMode 제거로 State SSOT 유지)
│   ├── EgasArch_Common_Metadata.sysml                # @SourceRef, @ValueStatus, @SafetyMechanism, @FailureMode 등
│   ├── EgasArch_Common_Signals.sysml                 # 경계·서브시스템·ECU 내부 신호 (Simulink Bus 대응)
│   ├── EgasArch_Common_Calc.sysml                    # 상태 판정 헬퍼 (isInState)
│   ├── EgasArch_Common_Catalog_EgasStandard.sysml    # EGAS v6.0 표준 상수 (qnaCycleMax=80ms 등)
│   ├── EgasArch_Common_Catalog_RequirementTargets.sysml # 성능/림프홈 목표치 (limpHomeTorqueLimit=50N*m 등)
│   └── EgasArch_Common_Catalog_SafetyTargets.sysml   # FTTI/FDTI/FRTI 및 SM-01~05 임계치·디바운스 상수 + assert constraint
├── 01_Requirements/                                  # [완료] Requirement Viewpoint (RV)
│   ├── 01_EgasArch_Obj_Objective.sysml               # 최상위 목표 (Hard/Soft Goal)
│   ├── 02_1_EgasArch_Needs_Concern.sysml             # 6개 이해관계자 관심사 및 충돌/기여 관계
│   ├── 02_2_EgasArch_Needs_Stakeholder.sysml         # Driver, SafetyRegulator, PlatformEngineer
│   ├── 02_3_EgasArch_Safety_Goal.sysml               # HARA(SZ-01~04) 및 SG-01(ASIL B, FTTI=1s)
│   ├── 02_4_EgasArch_Ctx_Context.sysml               # EGAS Fig 1 경계(8포트, 3서브시스템) & Top-Level SafeState
│   ├── 03_1_EgasArch_Shr_Requirement.sysml           # 이해관계자 요구사항 (Shr-01 ~ Shr-05)
│   ├── 03_2_EgasArch_Shr_Fsr.sysml                   # 기능 안전 요구사항 (FSR-01 ~ FSR-07)
│   ├── 03_3_EgasArch_Scn_Scenario.sysml              # 블랙박스 시나리오 (UC1~UC5, UC_Common)
│   ├── 03_4_EgasArch_Beh_Behavior.sysml              # 시스템 상태 머신 (EgasBehavior) & 8개 관찰 가능 액션
│   ├── 03_5_EgasArch_Val_Validation.sysml            # SG-01, Shr-01~05, FSR-01~07 밸리데이션 케이스
│   ├── 04_1_EgasArch_Sysr_Requirement.sysml          # 형식 템플릿 기반 시스템 요구사항 (SYSR-01 ~ SYSR-21)
│   └── 04_2_EgasArch_Sysr_L2Monitor.sysml            # Layer-1 SUD 요구사항 (SUD-L2-01 ~ SUD-L2-06)
├── 02_Functional/                                    # [완료] Functional Viewpoint (FV)
│   ├── EgasArch_Fbb_Function.sysml                   # 기능 블랙박스 (UF-01 ~ UF-15, UF-G1, 23개 #refinement)
│   └── EgasArch_Fwb_Function.sysml                   # 기능 화이트박스 (UF-G1-WB :> UF-G1, :>> 재정의, FN-01 ~ FN-26)
├── 03_Logical/                                       # [완료] Logical Viewpoint (LV)
│   ├── EgasArch_Lbb_Logical.sysml                    # 논리 블랙박스 (LBB-PED/ECU/THR/EGAS :> Context)
│   ├── EgasArch_Lwb_Logical.sysml                    # 논리 화이트박스 (8 LC, 15 명명 채널, SM-01~05, CCF 4건, FFI 2건)
│   ├── EgasArch_Lwb_L2Monitor.sysml                  # Layer-1 SUD-L2 (6개 내부 유닛, SUD 할당 및 SM-02~04 정제)
│   └── EgasArch_Lwb_Behavior.sysml                   # 말단 LC 상태 머신 4종 (SM-LC04/05/06, SM-SUD02)
├── 04_Technical/                                     # [예정] Technical Viewpoint (TV)
│   └── (HW 토폴로지, L3 독립 ASIC, 태스크 주기, 물리 배포 & SM ID 태깅)
└── 04_Views/                                         # [완료 / TV 추가 시 확장] Verification & Views
    ├── EgasArch_Ver_Verification.sysml               # 34개 검증 케이스 (FSR 7 + SYSR 21 + SUD 6)
    └── EgasArch_Ver_Views.sysml                      # SPES 뷰포인트 및 추적성 뷰 정의
```

---

## 3. SPES 2020 관점 간 추적성 및 모델 규모

```mermaid
flowchart LR
    RV["01_Requirements (RV)<br/>SG-01 · 7 FSR · 21 SYSR · 6 SUD-L2<br/>6 UC · EgasBehavior"]
    FV["02_Functional (FV)<br/>15 UF (UF-G1) :> 26 FN (UF-G1-WB)"]
    LV["03_Logical (LV)<br/>3 Subsystems · 6 ECU LCs · 6 SUD Units<br/>4 Leaf FSMs · 5 End-to-End SMs"]
    TV["04_Technical (TV - Planned)<br/>MCU · L3 ASIC · PowerStage<br/>Tasks (10ms/40ms) · CAN/SPI"]
    SIM["MathWorks Simulation<br/>System Composer + Simulink/Stateflow<br/>(SM-01 ~ SM-05 Fault Injection)"]
    RSN["SysML v2 Reasoner<br/>Traceability · Timing · CCF/FFI"]

    RV -- "#refinement dependency" --> FV
    FV -- "allocation (15 UF / 26 FN)" --> LV
    RV -- "satisfy (subject-safe) & #refinement" --> LV
    LV -- "deployment allocation (Planned)" --> TV
    TV --> SIM
    LV --> RSN
    TV --> RSN
```

| 구분 | 항목 | 커버리지 / 정합성 |
|---|---|---|
| **요구사항 (RV)** | `SG-01` (ASIL B), `Shr-01~05`, `FSR-01~07`, `SYSR-01~21`, `SUD-L2-01~06` | 고아 요구사항 0건 |
| **기능 (FV)** | `UF-01~15` (`EgasUserFunctions`), `FN-01~26` (`EgasUserFunctionsWb :> EgasUserFunctions`) | 8/8 경계 신호, 7/7 FSR, 21/21 SYSR, 8/8 Behavior 액션 100% 정제 |
| **논리 (LV)** | `LC-PED`, `LC-THR`, `LC-01~06` + Layer-1 `SUD-L2` 6개 유닛 + Leaf FSM 4종 | 15/15 UF, 26/26 FN, 8/8 SUD FN 100% 할당 |
| **안전 메커니즘** | End-to-End `SM-01` ~ `SM-05` (`occurrence`), CCF 4건, FFI 2건 | 참여 LC(`ref part`), 채널(`ref`), 목표 상태(`ref state`) 100% 강타입 참조 |
| **검증 (Views)** | `EgasArch_Ver_Verification` 34개 `verification def` | FSR 7/7 + SYSR 21/21 + SUD 6/6 (100%) |

---

## 4. 시뮬레이션 대상 End-to-End Safety Mechanism (`SM-01` ~ `SM-05`)

ISO 26262 정의에 따라 각 Safety Mechanism은 **검출 → 판단/확정 → 안전 상태 제어/집행 + 연결 채널 + 타이밍 버짓** 전체를 하나의 `occurrence` 체인으로 모델링했습니다.

| SM ID | 메커니즘 이름 | 모니터링 계층 | 검출·판단 LC → 제어·집행 LC | 목표 안전 상태 (`ref state`) | 주요 시뮬레이션 파라미터 (`SafetyTargets`) |
|---|---|---|---|---|---|
| **`SM-01`** | `sm01_PedalPlausibilityLimpHome` | L1 (`plausibility`) | `LC-PED`, `LC-01` → `LC-02` | `TorqueLimited` | `pvsDeviationLimit` (`5%`), `pvsConfirmationTime` (`50ms`), `limpHomeTorqueLimit` (`50 N*m`) |
| **`SM-02`** | `sm02_TorqueMonitoringSafeState` | L2 (`monitor`) | `LC-03`(`SUD-L2`) → `LC-04`, `LC-05` | `TorqueLimited` | `sudConfirmationTime` (`100ms`), `p1Fdti` (`500ms`), `p1Frti` (`300ms`), `sg01Ftti` (`1s`) |
| **`SM-03`** | `sm03_ThrottleActuatorIcoEscalation` | L2 (`monitor`) | `LC-THR`, `LC-05`, `LC-03`(`SUD-L2`) → `LC-04`, `LC-05` | `FuelCutOff` | `tpsDeviationLimit` (`5%`), `throttleTrackingErrorLimit` (`7%`), `tpsConfirmationTime` (`50ms`) |
| **`SM-04`** | `sm04_ExternalAndInputProtection` | L2 (`monitor`) | `LC-03`(`SUD-L2`), `LC-01` → `LC-02`, `LC-04` | `TorqueLimited` | `extRequestTimeout` (`100ms`), `aliveCounter`, `checksum` |
| **`SM-05`** | `sm05_L3ControllerMonitoringShutOff` | L3 (`questionAnswer`) | `LC-06`, `LC-02`(L3_SW) → `LC-05` (L1/L2 우회) | `FullCutOff` | `qnaCycleMax` (`80ms`), `l3WrongAnswerThreshold` (`3`), `l3Fdti` (`240ms`), `l3Frti` (`300ms`) |

---

## 5. 핵심 SysML v2 모델링 및 온톨로지 설계 원칙

- **단일 진실 공급원 (State SSOT)**: 중복되던 `OperatingMode` / `ModeChannel`을 제거하고 `EgasArch_Ctx_Context`의 `OffState` / `DrivingState` / `SafeState` (`TorqueLimited`, `FuelCutOff`, `FullCutOff`)와 `EgasBehavior`를 유일한 상태 기준으로 사용합니다.
- **BB → WB 상속 및 재정의 (`:>` / `:>>`)**: `EgasUserFunctionsWb :> EgasUserFunctions`로 블랙박스 인터페이스와 흐름을 상속하고 각 UF를 `:>>`로 재정의해 불필요한 1회용 `action def`를 제거했습니다.
- **엄격한 관계 분리 (`satisfy` vs `#refinement dependency` vs `allocation`)**:
  - `satisfy`: 요구사항의 `subject` 타입(`EgasSystem`, `EngineControlUnit`, `AccelerationPedal`, `ThrottleValve`)과 일치하는 `Part`에만 바인딩합니다.
  - `#refinement dependency`: 기능(`Action`), 세부 LC, SUD 유닛, `SM-01`~`SM-05`의 요구사항·행위 정제 추적에 사용합니다.
- **추론 가능한 강타입 안전 온톨로지**: `SM-01`~`SM-05`, CCF 4건, FFI 2건을 모두 `occurrence`로 선언하고 참여 컴포넌트(`ref part`), 명명된 채널(`ref : Connection`), 목표 안전 상태(`ref state`)를 문자열 대신 직접 모델 요소로 참조합니다.

---

## 6. 다음 단계 로드맵

1. **Technical Viewpoint (`04_Technical`) 구축**: 메인 MCU, 독립 L3 워치독 ASIC, 파워 스테이지, CAN/SPI 채널, 주기적 SW 태스크(`10 ms` / `40 ms`)를 정의하고 `LC → Task → HW` 배포 및 물리 컴포넌트별 `SM-01`~`SM-05` ID 태깅 완료
2. **SysML v2 Reasoner 시맨틱 검증**: `SG-01 → FSR → SYSR → SM → LC → HW` 추적성 완결성, `FDTI + FRTI ≤ FTTI` 수치 제약, 그리고 `ccfSharedEcu` / `indepL3FromL1L2`의 물리적 독립성 자동 추론
3. **MathWorks System Composer · Simulink/Stateflow 시뮬레이션**:
   - System Composer로 논리/물리 아키텍처 및 Bus 인터페이스 매핑(양방향 포트 `ThrottleControlPort`·`QnaPort`는 단방향 쌍으로 변환)
   - `EgasArch_Lwb_Behavior`의 4개 FSM을 Stateflow로 이식하고 1차 지연 엔진·스로틀 플랜트를 연결해 `SM-01` ~ `SM-05` 고장 주입 시뮬레이션 수행
4. **기술 블로그 시리즈 발행**: SysML v2 모델링, 온톨로지 추론, Simulink 연동 전 과정의 실전 인사이트 정리
