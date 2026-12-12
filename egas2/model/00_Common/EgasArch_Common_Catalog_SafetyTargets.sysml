package EgasArch_Common_Catalog_SafetyTargets {
    doc
    /* What: Authoritative ISO 26262 safety target catalog defining `SG-01` ASIL/FTTI, Path P1 (L2) and Path P3 (L3) FDTI/FRTI budgets, fault-detection thresholds/debounce times, and non-asserted budget consistency constraints.
     * Why: Provides a Single Source of Truth for all quantitative safety parameters so requirements, logical/physical safety mechanisms, Simulink fault-injection tests, and reasoner analyses stay synchronized.
     * Traceability: Derives from `EgasArch_Common_Catalog_EgasStandard`; consumed by `02_3_Safety_Goal`, `04_1_Sysr_Requirement`, `04_2_Sysr_L2Monitor`, `02_Lwb_Logical`, `04_Lwb_Behavior`, `04_Tv_Scenarios`, `05_VandV`, and `06_Views` (`VW-07`, `VW-11`, `VW-12`).
     * Tooling: Parameterizes Simulink/Stateflow debounce timers and thresholds (`VW-11`) and feeds `VER-ARCH-01` / `VW-12` timing-budget consistency checks.
     * Limitations: Timing budget constraints are intentionally non-asserted (evaluated in `VER-ARCH-01` rather than assumed as axioms); Path P2 (pedal fault to limp-home) carries no separate SG-01 FDTI/FRTI split.
     */
    private import EgasArch_Common_Units::*;
    private import FunctionalSafetySemanticLibrary::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SI::*;
    private import ScalarValues::Integer;
    private import EgasArch_Common_Catalog_EgasStandard::torqueMonitorDetectionReactionBenchmark;
    private import EgasArch_Common_Catalog_EgasStandard::qnaCycleMax;

    attribute sg01Asil : AsilLevel = AsilLevel::B {
        doc
        /* What: Authoritative ISO 26262 ASIL classification (`ASIL B`) for Safety Goal `SG-01` (`EGAS-e83`).
         * Role: Inherited across all ASIL-allocated logical components (`LC-01`–`06`, `SUD-L2`) and execution tasks without ASIL decomposition.
         * Limitations: Assumes uniform ASIL B inheritance; ASIL decomposition (`B(B)` / `A(B)`) is not applied in this architecture.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e83";
        }
    }

    attribute sg01Ftti : DurationQuantity = 1 [s] {
        doc
        /* What: Fault Tolerant Time Interval (FTTI) of Safety Goal `SG-01` (`EGAS-e87`).
         * Role: Top-level end-to-end timing ceiling governing `FttiConstraint`, all safety TSRs, `LSM-01`–`05`, `val-Sg-01`, and `VER-SM01`–`05`.
         * Limitations: Single scalar FTTI across all driving speeds; operating-point-dependent FTTI profiles are not modeled.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e87";
        }
    }

    // Timing budget of path P1 (torque excess to TorqueLimited), requirement level only: FDTI + FRTI <= FTTI.
    // Path P2 (pedal fault to limp home) has no timing in SG-01, so its FDTI, FRTI and FTTI stay tbd and have no value.
    attribute p1Fdti : DurationQuantity = torqueMonitorDetectionReactionBenchmark {
        doc
        /* What: Allocated Fault Detection Time Interval (FDTI) budget for Path P1 (Level 2 monitoring and sensor/external fault confirmation), bound to `torqueMonitorDetectionReactionBenchmark`.
         * Role: Detection budget target for `LSM-02`–`04`, `VER-SM01`–`04`, and `VER-ARCH-01`.
         * Limitations: Requirement-level allocation; worst-case physical detection latency is verified separately against this budget in `VER-ARCH-01`.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e435";
        }
    }

    attribute p1Frti : DurationQuantity = 300 [milli * s] {
        doc
        /* What: Allocated Fault Reaction Time Interval (FRTI) budget for Path P1 (L2 safe-state reaction and actuator output stage transition).
         * Role: Reaction budget target for `LSM-02`–`04`, `VER-SM02`–`04`, and `VER-ARCH-01`.
         * Limitations: Covers electronic control/switching reaction; full mechanical vehicle deceleration dynamics are outside ECU FRTI scope.
         */
        @SourceRef {
            document = "ISO 26262-1:2018";
            itemId = "FTTI, FDTI and FRTI definitions";
        }
    }

    attribute sudConfirmationTime : DurationQuantity = 100 [milli * s] {
        doc
        /* What: Debounce confirmation duration required by `excessJudgeUnit` (`SM-SUD02`) before confirming persistent torque excess.
         * Role: Parameterizes `ExcessJudgeStateMachine` (`after sudConfirmationTime`), `SUD-L2-02`, and `SCN-SM02` FDTI calculation.
         * Limitations: Fixed time debounce; counter-based or torque-integral-based confirmation algorithms are not modeled.
         */
        @SourceRef { document = "ISO 26262-1:2018"; itemId = "FTTI, FDTI and FRTI definitions"; }
    }

    attribute l3WrongAnswerThreshold : Integer = 3 {
        doc
        /* What: Consecutive wrong Q&A answer count threshold triggering independent Level 3 shut-off (`FullCutOff`).
         * Role: Drives `L3MonitorStateMachine` (`SM-LC06`), `l3Fdti` derivation, and `SCN-SM05` / `VER-ARCH-01` L3 FDTI calculation.
         * Limitations: Models a simple threshold counter without increment/decrement step asymmetry (e.g., +2/-1 error counter).
         */
        @SourceRef { document = "ISO 26262-1:2018"; itemId = "FTTI, FDTI and FRTI definitions"; }
    }

    attribute l3Fdti : DurationQuantity = l3WrongAnswerThreshold * qnaCycleMax {
        doc
        /* What: Derived Level 3 FDTI budget computed as `l3WrongAnswerThreshold * qnaCycleMax`.
         * Why: Guarantees algebraic consistency between Q&A threshold, maximum cycle period, and L3 FDTI without duplicating a hardcoded duration.
         * Links: Referenced by `SYSR-04`, `LSM-05`, `p3TimingBudget`, `VER-SM05`, and `VER-ARCH-01`.
         * Limitations: Assumes consecutive wrong answers without intermediate reset or SPI frame retransmission overhead.
         */
        @SourceRef { document = "ISO 26262-1:2018"; itemId = "FTTI, FDTI and FRTI definitions"; }
    }

    attribute l3Frti : DurationQuantity = 300 [milli * s] {
        doc
        /* What: Allocated Level 3 Fault Reaction Time Interval (FRTI) budget for independent hardware shut-off (`FullCutOff`).
         * Role: Reaction budget bound for `SYSR-04`, `LSM-05`, `p3TimingBudget`, `VER-SM05`, and `VER-ARCH-01`.
         * Limitations: Generous upper budget compared to hardware switching time (`powerStage.shutOffSwitchingTime`) to accommodate reset/lockout margin.
         */
        @SourceRef { document = "ISO 26262-1:2018"; itemId = "FTTI, FDTI and FRTI definitions"; }
    }

    // =========================================================================
    // Simulation-Ready Fault Detection Thresholds & Debounce Times (SM-01, SM-03, SM-04)
    // Used as Simulink / Stateflow parameterization targets alongside SM-02 & SM-05.
    // =========================================================================
    attribute pvsDeviationLimit : PercentQuantity = 5.0 as PercentQuantity {
        doc
        /* What: Maximum permissible channel discrepancy `|PVS1 - PVS2|` before flagging a pedal sensor plausibility error (`ERR-01`).
         * Role: Detection threshold parameter for `SCN-SM01` and Simulink SM-01 fault-injection tests.
         * Limitations: Constant percentage threshold; voltage-range or ADC-saturation bounds are not modeled separately.
         */
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e105", "EGAS-e445"); }
    }

    attribute pvsConfirmationTime : DurationQuantity = 50 [milli * s] {
        doc
        /* What: Debounce confirmation duration for a persistent PVS1/PVS2 channel deviation (`SM-01`).
         * Role: Contributes to worst-case SM-01 FDTI in `SCN-SM01` and `VER-ARCH-01`.
         * Limitations: Assumes deterministic debounce without transient noise-filtering hysteresis modeling.
         */
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e105", "EGAS-e107"); }
    }

    attribute tpsDeviationLimit : PercentQuantity = 5.0 as PercentQuantity {
        doc
        /* What: Maximum permissible channel discrepancy `|TPS1 - TPS2|` before flagging a throttle sensor plausibility fault (`ERR-03`).
         * Role: Parameterizes Simulink SM-03 throttle-sensor plausibility diagnostics (`UF-10`/`FN-14`).
         * Limitations: Constant percentage bound; cross-check against intake air-mass flow is modeled qualitatively.
         */
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e106", "EGAS-e468"); }
    }

    attribute throttleTrackingErrorLimit : PercentQuantity = 7.0 as PercentQuantity {
        doc
        /* What: Maximum permissible deviation between commanded and measured throttle angle before flagging actuator clamping/stuck fault (`ERR-04`).
         * Role: Detection threshold parameter for `SCN-SM03` and Simulink SM-03 actuator diagnostics (`UF-12`/`FN-22`).
         * Limitations: Static tracking threshold; spring-return dynamics and cold-weather friction margins are abstracted.
         */
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e109", "EGAS-e488"); }
    }

    attribute tpsConfirmationTime : DurationQuantity = 50 [milli * s] {
        doc
        /* What: Debounce confirmation duration for throttle sensor or actuator tracking errors (`SM-03`).
         * Role: Contributes to worst-case SM-03 FDTI in `SCN-SM03` and `VER-ARCH-01`.
         * Limitations: Shared confirmation bound for both TPS drift and stuck-actuator detection in this pilot model.
         */
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e106", "EGAS-e109"); }
    }

    attribute extRequestTimeout : DurationQuantity = 100 [milli * s] {
        doc
        /* What: Maximum permitted alive-counter or message reception timeout for external ECU torque-intervention CAN frames (`ERR-05`, `SM-04`).
         * Role: Detection threshold parameter for `SCN-SM04` and `VER-ARCH-01` SM-04 FDTI verification.
         * Limitations: Models timeout detection bound; CRC polynomial error detection is assumed instantaneous within one CAN frame cycle.
         */
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e51", "EGAS-e108", "EGAS-e494"); }
    }

    // Non-asserted timing budget allocation constraints (verified in VER-ARCH-01)
    constraint sudConfirmationWithinP1Fdti {
        doc
        /* What: Non-asserted timing-budget rule verifying that `sudConfirmationTime` does not exceed `p1Fdti`.
         * Why: Ensures the L2 debounce timer alone cannot exhaust the Path P1 detection budget.
         * Links: Evaluated by `VER-ARCH-01` (`catalogTimingBudgetsConsistent`) and exposed in `VW-12`.
         * Limitations: Static algebraic check only; task-period and sensor-bus delays are added in `VER-ARCH-01`.
         */
        sudConfirmationTime <= p1Fdti
    }

    constraint p1TimingBudget {
        doc
        /* What: Non-asserted ISO 26262 Path P1 budget rule verifying `p1Fdti + p1Frti <= sg01Ftti`.
         * Why: Ensures the allocated L2 detection and reaction budgets sum within the top-level Safety Goal FTTI.
         * Links: Evaluated by `VER-ARCH-01` and exposed in `VW-12`.
         * Limitations: Checks budget allocation consistency only, not actual worst-case implementation latency.
         */
        p1Fdti + p1Frti <= sg01Ftti
    }

    constraint p3TimingBudget {
        doc
        /* What: Non-asserted ISO 26262 Path P3 budget rule verifying `l3Fdti + l3Frti <= sg01Ftti`.
         * Why: Ensures the derived L3 Q&A detection budget and L3 hardware reaction budget fit within `sg01Ftti`.
         * Links: Evaluated by `VER-ARCH-01` and exposed in `VW-12`.
         * Limitations: Assumes `l3Fdti` equals `l3WrongAnswerThreshold * qnaCycleMax` without extra startup/reset latency.
         */
        l3Fdti + l3Frti <= sg01Ftti
    }

    constraint smDebounceWithinP1Fdti {
        doc
        /* What: Non-asserted budget rule verifying that SM-01, SM-03, and SM-04 confirmation/timeout bounds each stay within `p1Fdti`.
         * Why: Prevents misconfigured simulation debounce thresholds from violating the Path P1 detection budget.
         * Links: Evaluated by `VER-ARCH-01` and exposed in `VW-12`.
         * Limitations: Does not include bus transport delay or task sampling period; full end-to-end FDTI is checked in `VER-ARCH-01`.
         */
        pvsConfirmationTime <= p1Fdti and
        tpsConfirmationTime <= p1Fdti and
        extRequestTimeout <= p1Fdti
    }
} // package EgasArch_Common_Catalog_SafetyTargets
