package EgasArch_Common_Enums {
    doc
    /* EGAS project-specific and general system engineering enumerations.
     * Domain-independent ISO 26262 enumerations (`AsilLevel`, `SeverityClass`,
     * `ExposureClass`, `ControllabilityClass`, `FaultClass`, `DefectState`,
     * `ReactionKind`, `SafetyRequirementLevel`, `AsilOrigin`, `MechanismKind`,
     * `SmScopeKind`, `SmElementKind`, `SmAbstractionLevel`) are provided by
     * `FunctionalSafetySemanticLibrary::Types`.
     */

    enum def MonitoringLevel {
        enum L1;
        enum L2;
        enum L3;
    }

    enum def FaultModeKind {
        enum pvsChannelDeviation;
        enum tpsPlausibilityDrift;
        enum throttleActuatorStuck;
        enum torqueExcess;
        enum externalCanFault;
        enum controllerIntegrityFault;
    }

    enum def GoalKind {
        enum hard;
        enum soft;
    }

    enum def GoalRefinementKind {
        enum AND;
        enum OR;
    }

    enum def ScenarioKind {
        enum main;
        enum alternative;
        enum exception;
    }

    enum def InterventionKind {
        enum absolute;
        enum relative;
    }
} // package EgasArch_Common_Enums
