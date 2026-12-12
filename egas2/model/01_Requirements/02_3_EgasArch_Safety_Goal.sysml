package EgasArch_Safety_Goal {
    doc
    /* What: ISO 26262-3 Clause 6 Hazard Analysis & Risk Assessment (HARA) and Safety Goal package defining 4 hazardous events (`haraSz01`–`04`) and Safety Goal `SG-01` (`UnintendedAccelerationGoal`, ASIL B).
     * Why: Establishes the authoritative top-level functional safety target (`SZ-01`), FTTI, and allowable safe states (`TorqueLimited`, `FuelCutOff`, `FullCutOff`) for the EGAS item.
     * Traceability: Derived from `Concern-01`, `Concern-02`, and `Concern-04`; imports FTTI from `Catalog_SafetyTargets`; refined by `FSR-01`–`07` (`03_2_Shr_Fsr`); violated by `FAIL-01`–`03` (`EgasArch_Common_Faults`); validated by `val-Sg-01` (`05_1_Validation`).
     * Tooling: Anchors `VW-06` Safety Requirements Trace Matrix, `VW-07` Fault Propagation Ontology View, and `VW-13` V-Model Compliance Matrix.
     * Limitations: Covers the 4 standard EGAS v6.0 longitudinal-acceleration hazards (`SZ-01`–`04`); only `SZ-01` is safety-relevant (ASIL B) while `SZ-02`–`04` are excluded as QM.
     */
    private import RequirementDerivation::*;
    private import FunctionalSafetySemanticLibrary::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Needs_Concern::*;
    private import ScalarValues::*;

    #hara item haraSz01 {
        doc
        /* What: Safety-relevant hazardous event (`EGAS-e83`) for unintended vehicle acceleration rated `S2 / E4 / C2 -> ASIL B` per ISO 26262-3 Table 4.
         * Role: Sole hazardous event requiring safety-goal derivation (`sg01`) in the EGAS v6.0 scope.
         * Limitations: Represents the worst-case representative driving scenario rating without enumerating individual road/traffic sub-scenarios.
         */
        attribute :>> hazard = "Unintended vehicle acceleration";
        attribute :>> asil = AsilLevel::B;
        attribute :>> rating {
            attribute :>> severity = SeverityClass::S2;
            attribute :>> exposure = ExposureClass::E4;
            attribute :>> controllability = ControllabilityClass::C2;
            @SourceRef {
                document = "ISO 26262-3:2018";
                itemId = "Table 4";
            }
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e83";
        }
    }

    #hara item haraSz02 {
        doc
        /* What: Excluded QM hazardous event (`EGAS-e84`, `EGAS-e88`) for missing vehicle acceleration.
         * Role: Retained in HARA for audit completeness with explicit `exclusionReason` documenting driver controllability.
         * Limitations: No S/E/C tuple is attached because the event is excluded from safety-goal derivation.
         */
        attribute :>> hazard = "Missing vehicle acceleration";
        attribute :>> asil = AsilLevel::QM;
        attribute :>> exclusionReason =
            "Controllable by the driver, so excluded from consideration.";
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e84", "EGAS-e88");
        }
    }

    #hara item haraSz03 {
        doc
        /* What: Excluded QM hazardous event (`EGAS-e85`, `EGAS-e88`) for unintended vehicle deceleration.
         * Role: Retained in HARA for audit completeness with explicit `exclusionReason` documenting driver controllability.
         * Limitations: Excludes extreme highway rear-end collision edge cases outside standard EGAS v6.0 scope.
         */
        attribute :>> hazard = "Unintended vehicle deceleration";
        attribute :>> asil = AsilLevel::QM;
        attribute :>> exclusionReason =
            "Controllable by the driver, so excluded from consideration.";
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e85", "EGAS-e88");
        }
    }

    #hara item haraSz04 {
        doc
        /* What: Excluded QM hazardous event (`EGAS-e86`, `EGAS-e88`) for missing vehicle deceleration.
         * Role: Retained in HARA for audit completeness; primary braking deceleration is outside EGAS propulsion scope.
         * Limitations: Assumes independent service-brake authority remains available to the driver.
         */
        attribute :>> hazard = "Missing vehicle deceleration";
        attribute :>> asil = AsilLevel::QM;
        attribute :>> exclusionReason =
            "Controllable by the driver, so excluded from consideration.";
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e86", "EGAS-e88");
        }
    }

    #sg requirement <sg01> UnintendedAccelerationGoal {
        doc
        /* What: Top-level ISO 26262 Safety Goal (`SZ-01`, ASIL B) to prevent unintended vehicle acceleration within `sg01Ftti` by transitioning to `TorqueLimited`, `FuelCutOff`, or `FullCutOff`.
         * Why: Serves as the single authoritative safety root governing all FSRs, TSRs, L2 SUD requirements, safety mechanisms, and vehicle-level safety validation.
         * Links: Frames `unintendedAccelerationConcern`; derived from `Concern-01`, `02`, `04`; refined by `FSR-01`–`07`; validated by `val-Sg-01`.
         * Tooling: Root target of `VW-06`, `VW-07`, and `VW-13`; ASIL and FTTI are bound directly to `haraSz01.asil` and `Catalog_SafetyTargets::sg01Ftti` (anti-drift).
         * Limitations: Covers the entire `egasContext.egas` SoI boundary; subsystem-specific safety allocations are refined in `03_2_Shr_Fsr`.
         */
        frame unintendedAccelerationConcern;

        subject egasSystem :> egasContext.egas;
        :>> safetyGoalId = "SZ-01";
        :>> ftti = EgasArch_Common_Catalog_SafetyTargets::sg01Ftti;
        :>> hazardousEvent = haraSz01;
        :>> asil = hazardousEvent.asil;
        :>> safeState = (
            egasSystem.behavior.safeState.torqueLimited, egasSystem.behavior.safeState.fuelCutOff,
            egasSystem.behavior.safeState.fullCutOff
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e87";
        }
    }

    // Derivation traceability: Safety Concerns -> Safety Goal (SG-01)
    #derivation connection sg01FromUnintendedAcceleration {
        end #original concern ::> unintendedAccelerationConcern;
        end #derive requirement ::> sg01;
    }

    #derivation connection sg01FromHardwareFailure {
        end #original concern ::> hardwareFailureConcern;
        end #derive requirement ::> sg01;
    }

    #derivation connection sg01FromTorqueArbitration {
        end #original concern ::> torqueArbitrationConcern;
        end #derive requirement ::> sg01;
    }
} // package EgasArch_Safety_Goal
