package EgasArch_Common_Enums {
    doc
    /* Gasoline/Torque-item-specific enumerations for the EGAS project.
     * Reusable enumerations have been migrated to the 4 Semantic Libraries:
     *   - `FunctionalSafetySemanticLibrary::Types`: ISO 26262 enumerations (`AsilLevel`, etc.)
     *   - `SPES2020SemanticLibrary::RequirementsViewpoint`: `GoalKind`, `GoalRefinementKind`, `ScenarioKind`
     *   - `EgasSemanticLibrary::MonitoringLevels`: `MonitoringLevel` (L1, L2, L3)
     */

    enum def FaultModeKind {
        doc
        /* Project-specific fault modes for the gasoline E-Gas item (PVS/TPS/Throttle/Torque/CAN/MCU). */
        enum pvsChannelDeviation;
        enum tpsPlausibilityDrift;
        enum throttleActuatorStuck;
        enum torqueExcess;
        enum externalCanFault;
        enum controllerIntegrityFault;
    }

    enum def InterventionKind {
        doc
        /* External torque intervention mode on the engine torque arbitration interface. */
        enum absolute;
        enum relative;
    }
} // package EgasArch_Common_Enums
