package EgasArch_Common_Metadata {
    doc
    /* EGAS project-specific and general architecture metadata.
     * Domain-independent ISO 26262 metadata (`MitigatesFault`, `SafetyMechanism`)
     * and DFA constructs (`<CCF> CommonCauseFailure`, `<FFI> FreedomFromInterference`)
     * are provided by `FunctionalSafetySemanticLibrary`.
     */
    private import ScalarValues::*;
    private import FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis::SafetyMechanism;
    private import EgasArch_Common_Enums::GoalKind;
    private import EgasArch_Common_Enums::GoalRefinementKind;
    private import EgasArch_Common_Enums::MonitoringLevel;
    private import EgasArch_Common_Enums::FaultModeKind;

    metadata def SourceRef {
        attribute document : String;
        attribute itemId : String [0..*];
        attribute page : Integer [0..1];
    }

    metadata def GoalData {
        attribute kind : GoalKind;
        attribute refinement : GoalRefinementKind [0..1];
    }

    metadata def AbstractionLayer {
        attribute layer : Integer;
    }

    // EGAS-Specific Specialization of ISO 26262 SafetyMechanism
    metadata def EgasSafetyMechanism :> SafetyMechanism {
        doc
        /* EGAS-specific specialization of ISO 26262 `SafetyMechanism` adding
         * EGAS 3-level monitoring (`monitoringLevel`) and strongly-typed `targetFaults`.
         */
        attribute monitoringLevel : MonitoringLevel;
        attribute targetFaults : FaultModeKind [1..*];
    }
} // package EgasArch_Common_Metadata
