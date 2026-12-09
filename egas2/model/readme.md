# EGAS v6.0 SysML v2 Architecture Model (SPES 2020 Methodology)

EGAS v6.0 3-Level 모니터링 안전 개념을 **SPES 2020 방법론**에 따라 **OMG SysML v2 (Syside 호환)**로 모델링하고, 핵심 **Safety Mechanism 5종(`SM-01` ~ `SM-05`)**을 **SysML v2 시맨틱 추론(Ontology Reasoning)** 및 **MathWorks System Composer · Simulink/Stateflow 시뮬레이션**으로 검증하기 위한 MBSE 프로젝트입니다.

## 1. 프로젝트 목표

1. **EGAS v6.0 기반 SysML v2 모델 유효성 검증**: SPES 2020 4대 관점(RV → FV → LV → TV)과 V&V·Viewpoint/View 계층을 SysML v2 표준 문법(`:>`, `:>>`, `allocation`, `satisfy`, `#derivation`, `#refinement`, `occurrence`, `exhibit state`, `verification`, `viewpoint`/`view`)으로 일관되게 구축합니다.
2. **5개 Safety Mechanism의 MathWorks 시뮬레이션 연동**: 전체 시스템이 아닌 End-to-End Safety Mechanism 5종(`SM-01` ~ `SM-05`)을 System Composer 아키텍처와 Simulink/Stateflow 모델로 연동해 고장 주입(Fault Injection) 및 `FDTI + FRTI <= FTTI` 정량 검증을 수행합니다.
3. **온톨로지화 및 시맨틱 추론(Reasoning)**: 문자열(`String`) 기반 문서 모델을 배제하고 일급 고장 온톨로지(`SafetyFault` → `SafetyError` → `SafetyFailure`), 강타입 참조(`ref part`, `ref`, `ref state`), 형식 제약(`assert constraint`, `assume`/`require`)을 활용해 SysML v2 Reasoner로 추적성·타이밍·CCF/FFI 무결성을 자동 검증합니다.
4. **엔지니어링 인사이트 공유**: SysML v2 모델링, 온톨로지 추론, Simulink 연동 과정에서의 실전 설계 패턴과 도구 한계를 기술 블로그 시리즈로 정리합니다.

## 2. 프로젝트 디렉터리 및 패키지 구조 (총 34개 파일)

```text
.
├── 00_Common/                                        # [완료] 공통 타입·신호·카탈로그·고장 온톨로지 (9)
│   ├── EgasArch_Common_Units.sysml                   # 물리 단위(ISQ) 및 PercentQuantity
│   ├── EgasArch_Common_Enums.sysml                   # ASIL, MonitoringLevel, MechanismKind, SmElementKind(deploymentChain 포함) 등
│   ├── EgasArch_Common_Metadata.sysml                # @SourceRef, @ValueStatus, @SafetyMechanism(smId 포함), @MitigatesFault 등
│   ├── EgasArch_Common_Signals.sysml                 # 경계·서브시스템·ECU 내부 신호 (Simulink Bus 대응)
│   ├── EgasArch_Common_Calc.sysml                    # 상태 판정 헬퍼 (isInState)
│   ├── EgasArch_Common_Faults.sysml                  # ISO 26262-1 occurrence 기반 고장 온톨로지 (FLT-01~06 -> ERR-01~06 -> FAIL-01~03 -> SZ-01)
│   ├── EgasArch_Common_Catalog_EgasStandard.sysml    # EGAS v6.0 표준 상수 (qnaCycleMax=80ms, qnaQuestionCountMin=10 등)
│   ├── EgasArch_Common_Catalog_RequirementTargets.sysml # 성능/림프홈 목표치 (limpHomeTorqueLimit=50N*m 등)
│   └── EgasArch_Common_Catalog_SafetyTargets.sysml   # FTTI/FDTI/FRTI 및 SM-01~05 임계치·디바운스 상수 + assert constraint 5건
├── 01_Requirements/                                  # [완료] Requirement Viewpoint (RV, 11)
│   ├── 01_EgasArch_Obj_Objective.sysml               # 최상위 목표 (Hard/Soft Goal)
│   ├── 02_1_EgasArch_Needs_Concern.sysml             # 6개 이해관계자 관심사 및 충돌/기여 관계
│   ├── 02_2_EgasArch_Needs_Stakeholder.sysml         # Driver, SafetyRegulator, PlatformEngineer
│   ├── 02_3_EgasArch_Safety_Goal.sysml               # HARA(SZ-01~04) 및 SG-01(ASIL B, FTTI=1s)
│   ├── 02_4_EgasArch_Ctx_Context.sysml               # EGAS Fig 1 경계(8포트, 3서브시스템) & Top-Level SafeState
│   ├── 03_1_EgasArch_Shr_Requirement.sysml           # 이해관계자 요구사항 (Shr-01 ~ Shr-05)
│   ├── 03_2_EgasArch_Shr_Fsr.sysml                   # 기능 안전 요구사항 (FSR-01 ~ FSR-07)
│   ├── 03_3_EgasArch_Scn_Scenario.sysml              # 블랙박스 시나리오 (UC1~UC5, UC_Common)
│   ├── 03_4_EgasArch_Beh_Behavior.sysml              # 시스템 상태 머신 (EgasBehavior) & 8개 관찰 가능 액션
│   ├── 04_1_EgasArch_Sysr_Requirement.sysml          # 형식 템플릿 기반 시스템 요구사항 (SYSR-01 ~ SYSR-21)
│   └── 04_2_EgasArch_Sysr_L2Monitor.sysml            # Layer-1 SUD 요구사항 (SUD-L2-01 ~ SUD-L2-06)
├── 02_Functional/                                    # [완료] Functional Viewpoint (FV, 2)
│   ├── 01_EgasArch_Fbb_Function.sysml                # 기능 블랙박스 (UF-01 ~ UF-15, UF-G1, #refinement)
│   └── 02_EgasArch_Fwb_Function.sysml                # 기능 화이트박스 (UF-G1-WB :> UF-G1, :>> 재정의, FN-01 ~ FN-26)
├── 03_Logical/                                       # [완료] Logical Viewpoint (LV, 4)
│   ├── 01_EgasArch_Lbb_Logical.sysml                 # 논리 블랙박스 (LBB-PED/ECU/THR/EGAS :> Context)
│   ├── 02_EgasArch_Lwb_Logical.sysml                 # 논리 화이트박스 (8 LC, 15 명명 채널, LSM-01~05, CCF 4건, FFI 2건)
│   ├── 03_EgasArch_Lwb_L2Monitor.sysml               # Layer-1 SUD-L2 (6개 내부 유닛, SUD 할당 및 SM-02~04 정제)
│   └── 04_EgasArch_LwB_Logical_Behavior.sysml        # 말단 LC 상태 머신 4종 (SM-LC04/05/06, SM-SUD02)
├── 04_Physical/                                      # [완료] Technical Viewpoint (TV, 4)
│   ├── 01_egasArch_Tv_hardware.sysml                 # HW 노드 5개, 타입 지정 버스 10개, 물리 SM 8건(SM-CH/PT/HW), 전원/클럭 독립 제약
│   ├── 02_egasArch_Tv_Tasks.sysml                    # 스케줄러 2개, 주기 태스크 4개(SM-TK-01~04, Ts=10ms/40ms), 타이밍 제약 9건
│   ├── 03_egasArch_Tv_Deployment.sysml               # 배포 할당 19건, PSM-01~05(활성 SM 요소만 포함), CCF/FFI 제약 3건, #MitigatesFault
│   └── 04_egasArch_Tv_Scenarios.sysml                # SM-01~05 고장 주입 시나리오(SCN-SM01~05) & FDTI/FRTI/FTTI 산출
├── 05_VandV/                                         # [완료] ISO 26262 V-Model V&V (2)
│   ├── 05_1_EgasArch_Validation.sysml                # Clause 8 Validation 6건 (val-Sg-01, val-Shr-01~05)
│   └── 05_2_EgasArch_Verification.sysml              # Clause 7 Verification 8건 (VER-SM01~05, VER-ARCH-01~02, VER-NOM-01)
└── 06_Views/                                         # [완료] ISO/IEC/IEEE 42010 Viewpoints & Views (2)
    ├── 06_1_EgasArch_Viewpoint.sysml                 # 프로젝트 목표·이해관계자 기반 6개 Viewpoint (VP-01 ~ VP-06)
    └── 06_2_EgasArch_Views.sysml                     # 13개 구체 View (VW-01 ~ VW-13, @SafetyMechanism 필터 포함)
```

## 3. SPES 2020 관점 간 추적성 및 모델 규모

```mermaid
flowchart LR
    FLT["00_Common_Faults<br/>6 Faults -> 6 Errors -> 3 Failures -> SZ-01"]
    RV["01_Requirements (RV)<br/>SG-01 · 5 Shr · 7 FSR · 21 SYSR · 6 SUD-L2<br/>6 UC · EgasBehavior"]
    FV["02_Functional (FV)<br/>15 UF (UF-G1) :> 26 FN (UF-G1-WB)"]
    LV["03_Logical (LV)<br/>8 LCs · 6 SUD Units · 4 Leaf FSMs<br/>LSM-01~05 · 4 CCF · 2 FFI"]
    TV["04_Physical (TV)<br/>5 HW · 10 Buses · 4 Tasks · 9 Timing Asserts<br/>PSM-01~05 · SCN-SM01~05"]
    VV["05_VandV (V-Model)<br/>6 Validation (SG/Shr)<br/>8 Verification (5 SM + 2 Arch + 1 Nom)"]
    VW["06_Views<br/>6 Viewpoints (VP-01~06)<br/>13 Views (VW-01~13)"]
    SIM["MathWorks Simulation<br/>System Composer + Simulink/Stateflow<br/>(6 Test Sequences)"]
    RSN["SysML v2 Reasoner<br/>Timing · CCF/FFI · Fault Coverage"]

    FLT -. "#MitigatesFault / ref" .-> LV
    FLT -. "#MitigatesFault / ref" .-> TV
    RV -- "#refinement" --> FV
    FV -- "allocation (15 UF / 26 FN)" --> LV
    RV -- "satisfy & #refinement" --> LV
    LV -- "deployment (19 allocs / PSM->LSM)" --> TV
    TV --> VV
    RV -. "verify (0% overlap)" .-> VV
    VV --> VW
    TV --> SIM
    VV --> SIM
    TV --> RSN
    VV --> RSN
```

| 구분                             | 항목                                                                                                    | 커버리지 / 정합성                                                                 |
| :------------------------------- | :------------------------------------------------------------------------------------------------------ | :-------------------------------------------------------------------------------- |
| **고장 온톨로지 (`00_Common`)**  | `FLT-01~06` → `ERR-01~06` → `FAIL-01~03` → `SZ-01` (`occurrence`)                                       | 6/6 Faults `LSM`·`PSM`·`SCN`·`VER` 100% 연결                                      |
| **요구사항 (`01_Requirements`)** | `SG-01` (ASIL B), `Shr-01~05`, `FSR-01~07`, `SYSR-01~21`, `SUD-L2-01~06`                                | 고아 요구사항 0건                                                                 |
| **기능 (`02_Functional`)**       | `UF-01~15` (`EgasUserFunctions`), `FN-01~26` (`EgasUserFunctionsWb :> EgasUserFunctions`)               | 8/8 경계 신호, 7/7 FSR, 21/21 SYSR, 8/8 Behavior 액션 100% 정제                   |
| **논리 (`03_Logical`)**          | `LC-PED`, `LC-THR`, `LC-01~06` + Layer-1 `SUD-L2` 6개 유닛 + Leaf FSM 4종                               | 15/15 UF, 26/26 FN, 8/8 SUD FN 100% 할당                                          |
| **물리/기술 (`04_Physical`)**    | 5 HW 노드, 10 물리 채널, 2 스케줄러, 4 태스크, 9 타이밍 제약, 3 CCF/FFI 제약                            | `PSM-01~05` 활성 SM 요소만 포함(호스트 MCU·고장 대상 제외), 22개 고유 `smId` 태깅 |
| **V&V (`05_VandV`)**             | Validation 6건 (`SG-01`, `Shr-01~05`), Verification 8건 (`VER-SM01~05`, `VER-ARCH-01~02`, `VER-NOM-01`) | V-Model 중복 0건, FSR 7/7 + SYSR 21/21 + SUD-L2 6/6 (100%)                        |
| **뷰 (`06_Views`)**              | 6 Viewpoints (`VP-01~06`) ↔ 13 Views (`VW-01~13`)                                                       | 이해관계자 3/3, 관심사 6/6, 아키텍처·V&V 패키지 28/28 (100%) 노출                 |

## 4. End-to-End Safety Mechanism (`SM-01` ~ `SM-05`) 및 타이밍 검증 요약

각 Safety Mechanism은 **고장(`FLT`) → 검출(`Detection`) → 반응(`Reaction`) → 안전 상태(`SafeState`)**에 실제 참여하는 요소만 포함하며(단순 호스트 `mcu` 및 고장 대상 센서·액추에이터 제외), `04_Physical/04_egasArch_Tv_Scenarios.sysml`과 1:1로 연동됩니다.

| SM 체인 (`LSM` / `PSM`)                                   | 대상 고장 (`FLT`)             | 검출 SM (Task · 채널 · HW)                                           | 반응 SM (Task · 포트/채널 · HW)                                                                   | 목표 안전 상태  | 최악 FDTI / FRTI / FTTI (`SCN`)                |
| :-------------------------------------------------------- | :---------------------------- | :------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------ | :-------------- | :--------------------------------------------- |
| **`LSM-01` / `PSM-01`**<br>Pedal Plausibility & Limp-Home | `FLT-01` (PVS 편차)           | `TASK-L1`(`SM-TK-01`), `pvsAnalogBus`(`SM-CH-03`)                    | `TASK-L1`(`SM-TK-01`, L1 Limp-Home)                                                               | `TorqueLimited` | `61 ms` / `10 ms` / **`71 ms`** `<= 1000 ms`   |
| **`LSM-02` / `PSM-02`**<br>Torque Monitoring Safe State   | `FLT-02` (토크 초과)          | `TASK-L2M`(`SM-TK-02`), `pvsAnalogBus`, `engineSensorBus`            | `TASK-L2R`(`SM-TK-03`), `powerStage`(`SM-HW-02`)                                                  | `TorqueLimited` | `111 ms` / `15 ms` / **`126 ms`** `<= 1000 ms` |
| **`LSM-03` / `PSM-03`**<br>Throttle / Actuator ICO        | `FLT-03`, `FLT-04` (TPS/고착) | `TASK-L2M`(`SM-TK-02`), `tpsAnalogBus`(`SM-CH-03`)                   | `TASK-L2R`(`SM-TK-03`), `l2IcoOut`(`SM-PT-01`), `l2IcoLine`(`SM-CH-04`), `powerStage`(`SM-HW-02`) | `FuelCutOff`    | `61 ms` / `16 ms` / **`77 ms`** `<= 1000 ms`   |
| **`LSM-04` / `PSM-04`**<br>External CAN Request Guard     | `FLT-05` (CAN 오류/타임아웃)  | `TASK-L2M`(`SM-TK-02`), `vehicleCanBus`(`SM-CH-01`)                  | `TASK-L2R`(`SM-TK-03`), `powerStage`(`SM-HW-02`)                                                  | `TorqueLimited` | `112 ms` / `15 ms` / **`127 ms`** `<= 1000 ms` |
| **`LSM-05` / `PSM-05`**<br>L3 Independent Shut-Off        | `FLT-06` (MCU 무결성 결함)    | `l3Asic`(`SM-HW-01`), `TASK-L3`(`SM-TK-04`), `spiQnaBus`(`SM-CH-02`) | `hardwiredShutOffOut`(`SM-PT-02`), `l3ShutOffLine`(`SM-CH-04`), `powerStage`(`SM-HW-02`)          | `FullCutOff`    | `121 ms` / `6 ms` / **`127 ms`** `<= 1000 ms`  |

## 5. Viewpoint ↔ View 매핑 (`06_Views`)

| Viewpoint (`06_1`)                             | 대응 목표                  | 매핑된 Views (`06_2`, `satisfy`)                                                                                     |
| :--------------------------------------------- | :------------------------- | :------------------------------------------------------------------------------------------------------------------- |
| **`VP-01`** `SpesArchitectureViewpoint`        | 목표 1 (SPES 4대 관점)     | `VW-01` Context 경계, `VW-02` 시나리오(UC1~5), `VW-03` 기능(FBB/FWB), `VW-04` 논리(LBB/LWB/SUD), `VW-05` HW 토폴로지 |
| **`VP-02`** `FunctionalSafetyConceptViewpoint` | 목표 1·3 (안전 개념·Fault) | `VW-06` 요구사항 파생 추적표, `VW-07` Fault 전파 온톨로지 뷰                                                         |
| **`VP-03`** `SafetyMechanismChainViewpoint`    | 목표 2 (5개 SM 체인)       | `VW-08` `@SafetyMechanism` 22개 필터 매트릭스(`::**`), `VW-09` SM 배포·할당 뷰                                       |
| **`VP-04`** `SimulinkSimulationViewpoint`      | 목표 2 (MathWorks 연동)    | `VW-10` Stateflow FSM 뷰, `VW-11` Simulink Test 고장 주입 뷰(6개 시퀀스)                                             |
| **`VP-05`** `OntologyReasoningViewpoint`       | 목표 3 (Reasoner 추론)     | `VW-12` 타이밍 9건·CCF 4건·FFI 2건·`VER-ARCH-01/02` 형식 감사 매트릭스                                               |
| **`VP-06`** `VandVCoverageViewpoint`           | 목표 1~4 (V-Model V&V)     | `VW-13` Validation(6건) vs Verification(8건) 비중복 100% 준수 매트릭스                                               |

## 6. 핵심 SysML v2 모델링 및 온톨로지 설계 원칙

- **단일 진실 공급원 (State SSOT)**: `EgasArch_Ctx_Context`의 `OffState` / `DrivingState` / `SafeState` (`TorqueLimited`, `FuelCutOff`, `FullCutOff`)와 `EgasBehavior`를 유일한 상태 기준으로 사용합니다.
- **일급 고장 온톨로지 (`occurrence`)**: 신호 흐름(`item`)과 구분해 수명(lifetime)을 가진 고장 현상(`SafetyFault` → `SafetyError` → `SafetyFailure`)을 `occurrence`로 모델링하고 `#MitigatesFault`로 완화 커버리지를 추적합니다.
- **활성 SM 요소 단일 식별 (`@SafetyMechanism.smId`)**: 호스트(`mcu`)와 고장 대상(`pedalHw`, `throttleHw`)을 배제하고, 실제 검출·반응 요소 22개에만 개별 고유 ID(`LSM-01~05`, `SM-CH-01~04`, `SM-PT-01~02`, `SM-HW-01~02`, `SM-TK-01~04`, `PSM-01~05`)를 부여합니다.
- **엄격한 V-Model & 관계 분리**:
  - `satisfy`: 요구사항의 `subject` 타입과 일치하는 `Part`에만 바인딩하고, Action·세부 LC·SUD·LSM·PSM은 `#refinement dependency`로 추적합니다.
  - `05_VandV`: Clause 8 Validation(`SG-01`, `Shr-01~05`)과 Clause 7 Verification(`FSR-01~07`, `SYSR-01~21`, `SUD-L2-01~06`)을 중복 없이 분리하고, 실행·추론 가능한 `verification` usage로 선언합니다.

## 7. 다음 단계 로드맵

1. **SysML v2 Reasoner 시맨틱 검증 실행**: `VW-12` (`VER-ARCH-01` / `VER-ARCH-02`) 기준으로 `SG-01 → FSR → SYSR → LSM → PSM → FLT` 추적성, 9개 타이밍 제약(`FDTI + FRTI <= FTTI`), 4개 CCF·2개 FFI 물리 독립성을 자동 추론
2. **MathWorks System Composer · Simulink/Stateflow 시뮬레이션 구현**:
   - `VW-03`/`VW-04`/`VW-05` 기반으로 System Composer 논리·물리 아키텍처 및 Bus 인터페이스 구성(양방향 포트 `ThrottleControlPort`·`QnaPort`는 단방향 쌍으로 변환)
   - `VW-10`의 4개 Leaf FSM을 Stateflow로 이식하고, `VW-11`의 6개 시퀀스(`VER-SM01~05` + `VER-NOM-01`)를 Simulink Test로 실행 검증
3. **기술 블로그 시리즈 발행**: SPES 2020 SysML v2 모델링, `occurrence` 기반 ISO 26262 온톨로지 추론, 34개 문서식 테스트 → 8개 실행·추론 V&V 압축 패턴, Simulink 연동 인사이트 정리
