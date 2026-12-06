package EgasArch_Common_Metadata {
    private import EgasArch_Common_Enums::*;
    private import ScalarValues::*;

    metadata def SourceRef {
        attribute document : String;
        attribute itemId : String [0..*];
        attribute page : Integer [0..1];
    }

    metadata def ValueStatus {
        attribute status : ValueStatusKind;
        attribute reviewer : String [0..1];
        attribute rationale : String [0..1];
    }

    metadata def GoalData {
        attribute kind : GoalKind;
        attribute refinement : GoalRefinementKind [0..1];
    }

    metadata def GoalConflict;

    metadata def GoalContribution;

    metadata def MitigatesFault;

    // =========================================================================
    // Upgraded Safety Mechanism Metadata (Zero String Fields -> Reasoner-Ready)
    // `derivedFrom` is removed; FSR traceability is expressed via #refinement dependency.
    // =========================================================================
    metadata def SafetyMechanism {
        doc
        /* Upgraded ISO 26262 Safety Mechanism metadata: classifies mechanism kind,
         * scope (detection/reaction/endToEnd), element kind, abstraction level,
         * EGAS monitoring level, and strongly-typed targetFaults.
         */
        attribute smId : String;
        attribute kind : MechanismKind;
        attribute scope : SmScopeKind;
        attribute elementKind : SmElementKind;
        attribute abstractionLevel : SmAbstractionLevel;
        attribute monitoringLevel : MonitoringLevel;
        attribute targetFaults : FaultModeKind [1..*];
    }

    metadata def FailureMode {
        doc
        /* Common cause failure of a shared input or resource. */
        attribute mode : String;
        attribute effect : String;
        attribute propagatesTo : String [1..*];
        attribute detectedBy : String [0..*];
    }

    metadata def IndependenceConstraint {
        doc
        /* Intended independence of a monitoring path and its freedom-from-interference (FFI) targets. */
        attribute path : String [1..*];
        attribute isolatedFrom : String [1..*];
        attribute sharedResources : String [0..*];
        attribute ffiTargets : String [0..*];
        attribute demonstrated : Boolean;
    }

    metadata def AbstractionLayer {
        attribute layer : Integer;
    }

    metadata def SafetyRequirementData {
        attribute level : SafetyRequirementLevel;
        attribute asil : AsilLevel default AsilLevel::B;
        attribute asilOrigin : AsilOrigin;
    }
} // package EgasArch_Common_Metadata
