package EgasArch_Common_Catalog_EgasStandard {
    private import EgasArch_Common_Units::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import ScalarValues::*;
    private import SI::*;

    attribute qnaCycleMax : DurationQuantity = 80 [milli * s] {
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e369";
        }
    }

    attribute qnaQuestionCountMin : Integer = 10 {
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e340", "EGAS-e383");
        }
    }

    attribute torqueMonitorDetectionReactionBenchmark : DurationQuantity = 500 [milli * s] {
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e435";
        }
    }

    attribute shutdownPathTestIntervalDriveCycles : Integer = 1 {
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e403";
        }
    }

    attribute romIntegrityTestIntervalDriveCycles : Integer = 1 {
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e642";
        }
    }

    attribute engineStartRequiresSuccessfulShutdownPathTest : Boolean = true {
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e404";
        }
    }
} // package EgasArch_Common_Catalog_EgasStandard
