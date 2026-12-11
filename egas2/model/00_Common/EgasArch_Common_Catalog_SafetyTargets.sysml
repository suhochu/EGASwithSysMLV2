package EgasArch_Common_Catalog_SafetyTargets {
    private import EgasArch_Common_Units::*;
    private import FunctionalSafetySemanticLibrary::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SI::*;
    private import ScalarValues::Integer;
    private import EgasArch_Common_Catalog_EgasStandard::torqueMonitorDetectionReactionBenchmark;
    private import EgasArch_Common_Catalog_EgasStandard::qnaCycleMax;

    attribute sg01Asil : AsilLevel = AsilLevel::B {
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e83";
        }
    }

    attribute sg01Ftti : DurationQuantity = 1 [s] {
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e87";
        }
    }

    // Timing budget of path P1 (torque excess to TorqueLimited), requirement level only: FDTI + FRTI <= FTTI.
    // Path P2 (pedal fault to limp home) has no timing in SG-01, so its FDTI, FRTI and FTTI stay tbd and have no value.
    attribute p1Fdti : DurationQuantity = torqueMonitorDetectionReactionBenchmark {
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e435";
        }
    }

    attribute p1Frti : DurationQuantity = 300 [milli * s] {
        @SourceRef {
            document = "ISO 26262-1:2018";
            itemId = "FTTI, FDTI and FRTI definitions";
        }
    }

    attribute sudConfirmationTime : DurationQuantity = 100 [milli * s] {
        @SourceRef { document = "ISO 26262-1:2018"; itemId = "FTTI, FDTI and FRTI definitions"; }
    }

    attribute l3WrongAnswerThreshold : Integer = 3 {
        @SourceRef { document = "ISO 26262-1:2018"; itemId = "FTTI, FDTI and FRTI definitions"; }
    }

    attribute l3Fdti : DurationQuantity = l3WrongAnswerThreshold * qnaCycleMax {
        doc
        /* Derived L3 FDTI budget: wrong-answer threshold multiplied by max Q&A cycle (3 * 80 ms = 240 ms). */
        @SourceRef { document = "ISO 26262-1:2018"; itemId = "FTTI, FDTI and FRTI definitions"; }
    }

    attribute l3Frti : DurationQuantity = 300 [milli * s] {
        @SourceRef { document = "ISO 26262-1:2018"; itemId = "FTTI, FDTI and FRTI definitions"; }
    }

    // =========================================================================
    // Simulation-Ready Fault Detection Thresholds & Debounce Times (SM-01, SM-03, SM-04)
    // Used as Simulink / Stateflow parameterization targets alongside SM-02 & SM-05.
    // =========================================================================
    attribute pvsDeviationLimit : PercentQuantity = 5.0 as PercentQuantity {
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e105", "EGAS-e445"); }
    }

    attribute pvsConfirmationTime : DurationQuantity = 50 [milli * s] {
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e105", "EGAS-e107"); }
    }

    attribute tpsDeviationLimit : PercentQuantity = 5.0 as PercentQuantity {
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e106", "EGAS-e468"); }
    }

    attribute throttleTrackingErrorLimit : PercentQuantity = 7.0 as PercentQuantity {
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e109", "EGAS-e488"); }
    }

    attribute tpsConfirmationTime : DurationQuantity = 50 [milli * s] {
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e106", "EGAS-e109"); }
    }

    attribute extRequestTimeout : DurationQuantity = 100 [milli * s] {
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e51", "EGAS-e108", "EGAS-e494"); }
    }

    // Non-asserted timing budget allocation constraints (verified in VER-ARCH-01)
    constraint sudConfirmationWithinP1Fdti {
        doc
        /* SUD excess confirmation time stays within P1 FDTI. */
        sudConfirmationTime <= p1Fdti
    }

    constraint p1TimingBudget {
        doc
        /* SG-01 path P1: FDTI plus FRTI stay within the FTTI. */
        p1Fdti + p1Frti <= sg01Ftti
    }

    constraint p3TimingBudget {
        doc
        /* SG-01 path P3: L3 FDTI plus L3 FRTI stay within the FTTI. */
        l3Fdti + l3Frti <= sg01Ftti
    }

    constraint smDebounceWithinP1Fdti {
        doc
        /* SM-01, SM-03, and SM-04 pilot confirmation/timeout bounds stay within P1 FDTI. */
        pvsConfirmationTime <= p1Fdti and
        tpsConfirmationTime <= p1Fdti and
        extRequestTimeout <= p1Fdti
    }
} // package EgasArch_Common_Catalog_SafetyTargets
