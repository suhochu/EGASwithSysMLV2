package EgasArch_Common_Enums {
    doc
    /* What: Project-specific enumerations for the gasoline Electronic Throttle Control (EGAS) item (`FaultModeKind`, `InterventionKind`).
     * Why: Isolates item-specific fault and torque-arbitration enum values here while reusable ISO 26262, SPES 2020, and EGAS monitoring enums reside in the 4 Semantic Libraries.
     * Traceability: Imported by `EgasArch_Common_Metadata` (`EgasItemSafetyMechanism.targetFaults`), `EgasArch_Common_Signals` (`TorqueInterventionRequest`), `03_Logical`, and `04_Physical`.
     * Tooling: Provides closed-world, strongly-typed fault-mode enums for reasoner-based SM coverage verification (`VW-08`, `VW-12`).
     * Limitations: Scoped to the gasoline air-measured EGAS item; diesel or EV propulsion fault modes require separate project enum packages.
     */

    enum def FaultModeKind {
        doc
        /* What: Closed-world enumeration of the 6 safety-relevant fault modes for the gasoline EGAS item (`pvsChannelDeviation`, `tpsPlausibilityDrift`, `throttleActuatorStuck`, `torqueExcess`, `externalCanFault`, `controllerIntegrityFault`).
         * Role: Bound to `@EgasItemSafetyMechanism.targetFaults` across LV and TV to replace unvalidated strings in reasoner coverage checks.
         * Limitations: Covers the 6 primary single-point fault modes corresponding to `FLT-01`–`06`; secondary/latent fault sub-modes are abstracted.
         */
        enum pvsChannelDeviation;
        enum tpsPlausibilityDrift;
        enum throttleActuatorStuck;
        enum torqueExcess;
        enum externalCanFault;
        enum controllerIntegrityFault;
    }

    enum def InterventionKind {
        doc
        /* What: Mode classification (`absolute` vs. `relative`) for external ECU torque intervention requests on the engine torque arbitration interface.
         * Role: Parameterizes `TorqueInterventionRequest.interventionType` in `EgasArch_Common_Signals`.
         * Limitations: Does not distinguish ramp-rate-limited vs. step interventions.
         */
        enum absolute;
        enum relative;
    }
} // package EgasArch_Common_Enums
