package EgasArch_Needs_Stakeholder {
    doc
    /* What: Stakeholder role definition package specializing `Stakeholder` (`SystemArchitectureSemanticLibrary`) for the 3 primary EGAS stakeholder groups (`Driver`, `SafetyRegulator`, `PlatformEngineer`).
     * Why: Establishes stakeholder priorities and physical operator interfaces (`Driver` pedal/brake ports) referenced by concerns, context, scenarios, and ISO/IEC/IEEE 42010 viewpoints.
     * Traceability: Imported by `02_1_Needs_Concern`, `02_4_Ctx_Context`, `03_3_Scn_Scenario`, and `06_1_Viewpoints` (3/3 stakeholder coverage).
     * Tooling: Enables automated ISO/IEC/IEEE 42010 checks verifying every defined stakeholder is addressed by at least one viewpoint.
     * Limitations: Covers operational and safety-engineering stakeholders only; manufacturing, dealership service, and end-of-life stakeholders are out of scope.
     */
    private import SystemArchitectureSemanticLibrary::StakeholdersAndObjectives::*;

    part def Driver :> Stakeholder {
        private import EgasArch_Ctx_Context::*;
        doc
        /* What: Human vehicle operator stakeholder (`Critical` priority) directly actuating accelerator and brake pedals via conjugated boundary ports.
         * Why: Acts both as a stakeholder framing safety/drivability concerns and as an active runtime actor in `egasContext` and operational use cases (`UC1`, `UC2`, `UC5`).
         * Links: Instantiated as `egasContext.driver`; owns `P_pedalActuation` and `P_brakeActuation`; referenced in `Concern-01`, `04`, `05`, `06` and `VP-01`, `02`, `06`.
         * Limitations: Cruise control stalk actuation and visual observation of `dashboard` warnings are modeled on external `ccLever` and `dashboard` parts rather than dedicated `Driver` ports.
         */
        :>> priority = StakeholderPriorityKind::Critical;
        port P_pedalActuation : ~DriverPedalActuationPort;
        port P_brakeActuation : ~DriverBrakeActuationPort;
    }

    part def SafetyRegulator :> Stakeholder {
        doc
        /* What: Regulatory and functional safety assessment stakeholder (`Critical` priority) overseeing ISO 26262 compliance and fail-safe reliability.
         * Why: Represents the authority requiring traceable HARA, Safety Goal, DFA (CCF/FFI), and V-Model V&V evidence.
         * Links: Referenced in `Concern-01`, `02`, `03` and viewpoints `VP-01`, `02`, `03`, `05`, `06`.
         * Limitations: Non-runtime governance stakeholder with no physical boundary ports on `egasContext`.
         */
        :>> priority = StakeholderPriorityKind::Critical;
    }

    part def PlatformEngineer :> Stakeholder {
        doc
        /* What: Systems/platform architect stakeholder (`High` priority) responsible for multi-source torque arbitration, 3-level architecture decomposition, and Simulink/reasoner integration.
         * Why: Represents the engineering consumer of SPES 2020 architecture views, deployment mappings, and simulation artifacts.
         * Links: Referenced in `Concern-04` and viewpoints `VP-01`, `03`, `04`, `05`.
         * Limitations: Consolidates systems, software, and hardware architect roles into a single stakeholder definition.
         */
        :>> priority = StakeholderPriorityKind::High;
    }
} // package EgasArch_Needs_Stakeholder
