package EgasArch_Common_Catalog_EgasStandard {
    doc
    /* What: Normative parameter catalog holding authoritative EGAS v6.0 standard benchmarks, Level 3 Q&A protocol bounds, and pre-start self-test rules.
     * Why: Establishes a Single Source of Truth (SSOT) for standard-mandated constants so requirements, tasks, and verification cases never duplicate magic numbers.
     * Traceability: Referenced by `EgasArch_Common_Catalog_SafetyTargets`, `04_1_EgasArch_Sysr_Requirement` (`SYSR-04`), `05_2_EgasArch_Verification` (`VER-ARCH-01`), and views (`VW-07`, `VW-11`, `VW-12`).
     * Tooling: Exposed to Simulink Test parameter workspaces (`VW-11`) and SysML v2 reasoner compliance checks (`VW-12`, `VER-ARCH-01`).
     * Limitations: Captures scalar EGAS v6.0 normative bounds only; project-specific calibration tables and OEM-specific diagnostic tolerances are out of scope.
     */
    private import EgasArch_Common_Units::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import ScalarValues::*;
    private import SI::*;

    attribute qnaCycleMax : DurationQuantity = 80 [milli * s] {
        doc
        /* What: Maximum permitted Level 3 Q&A supervision cycle period mandated by EGAS v6.0 (`EGAS-e369`).
         * Role: Upper bound for `l3QnaTask.period` (`VER-ARCH-01`), `SYSR-04`, and derived `l3Fdti` calculation in `Catalog_SafetyTargets`.
         * Limitations: Nominal upper bound only; does not account for SPI bus jitter or clock drift margin.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e369";
        }
    }

    attribute qnaQuestionCountMin : Integer = 10 {
        doc
        /* What: Minimum number of distinct diagnostic questions required in the Level 3 Q&A challenge set (`EGAS-e340`, `EGAS-e383`).
         * Role: Bound referenced by `SYSR-04` (`minQuestionCount`) to prevent trivial replay or stuck-response masking.
         * Limitations: Specifies minimum cardinality only; does not specify question entropy or test-path distribution.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e340", "EGAS-e383");
        }
    }

    attribute torqueMonitorDetectionReactionBenchmark : DurationQuantity = 500 [milli * s] {
        doc
        /* What: EGAS v6.0 benchmark duration for Level 2 torque-monitoring detection and reaction (`EGAS-e435`).
         * Role: Anchors `p1Fdti` in `Catalog_SafetyTargets` as the baseline Path P1 detection budget.
         * Limitations: Industry reference benchmark; vehicle-specific FTTI/FDTI budgets may require tighter OEM calibration.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e435";
        }
    }

    attribute shutdownPathTestIntervalDriveCycles : Integer = 1 {
        doc
        /* What: Required execution interval (in driving cycles) for the independent shutdown-path self-test (`EGAS-e403`).
         * Role: Ensures latent faults in the hardware shut-off path are detected at least once per driving cycle.
         * Limitations: Parameterized for reference only; dynamic pre-start test sequencing is not yet modeled in `04_Tv_Scenarios`.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e403";
        }
    }

    attribute romIntegrityTestIntervalDriveCycles : Integer = 1 {
        doc
        /* What: Required execution interval (in driving cycles) for ECU ROM integrity verification (`EGAS-e642`).
         * Role: Supports `SYSR-20` programming-integrity monitoring against latent memory corruption.
         * Limitations: Does not specify CRC polynomial strength or background vs. startup memory-scan partitioning.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e642";
        }
    }

    attribute engineStartRequiresSuccessfulShutdownPathTest : Boolean = true {
        doc
        /* What: Normative gating flag requiring a passed shutdown-path test before engine start is permitted (`EGAS-e404`).
         * Role: Constrains `StartupSelfTestStatus.engineStartPermitted` semantics during pre-start initialization.
         * Limitations: Modeled as a static policy flag; crank-inhibit state transitions are abstracted outside `EgasBehavior`.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e404";
        }
    }
} // package EgasArch_Common_Catalog_EgasStandard
