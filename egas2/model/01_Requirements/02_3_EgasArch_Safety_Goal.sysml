package EgasArch_Safety_Goal {
    private import RequirementDerivation::*;
    private import Functional_Safety_Metadata::*;
    private import EgasArch_Common_Metadata::SourceRef;
    private import EgasArch_Common_Metadata::ValueStatus;
    private import EgasArch_Common_Enums::ValueStatusKind;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Needs_Concern::*;
    private import ScalarValues::*;

    #hara item haraSz01 {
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
            @ValueStatus {
                status = ValueStatusKind::pilotAssumed;
                rationale =
                    "EGAS gives no S/E/C; S2, E4, C2 are chosen so that ISO 26262-3 Table 4 yields the EGAS ASIL B. Pending user approval.";
            }
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e83";
        }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale = "The safety goal, hazardous event, and ASIL are given by EGAS.";
        }
    }

    #hara item haraSz02 {
        attribute :>> hazard = "Missing vehicle acceleration";
        attribute :>> asil = AsilLevel::QM;
        attribute :>> exclusionReason =
            "Controllable by the driver, so excluded from consideration.";
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e84", "EGAS-e88");
        }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale = "ASIL QM and the exclusion are given by EGAS; S/E/C are not evaluated.";
        }
    }

    #hara item haraSz03 {
        attribute :>> hazard = "Unintended vehicle deceleration";
        attribute :>> asil = AsilLevel::QM;
        attribute :>> exclusionReason =
            "Controllable by the driver, so excluded from consideration.";
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e85", "EGAS-e88");
        }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale = "ASIL QM and the exclusion are given by EGAS; S/E/C are not evaluated.";
        }
    }

    #hara item haraSz04 {
        attribute :>> hazard = "Missing vehicle deceleration";
        attribute :>> asil = AsilLevel::QM;
        attribute :>> exclusionReason =
            "Controllable by the driver, so excluded from consideration.";
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e86", "EGAS-e88");
        }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale = "ASIL QM and the exclusion are given by EGAS; S/E/C are not evaluated.";
        }
    }

    #sg requirement <sg01> UnintendedAccelerationGoal {
        doc
        /* Prevent unintended acceleration of the vehicle (EGAS safety goal SZ-01); ASIL and FTTI come from Catalog_SafetyTargets. */
        frame concern unintendedAcceleration;

        subject egasSystem :>> egasContext.egas;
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
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Covers safeState only; ASIL and FTTI status are in the catalog. EGAS requires a safe state but does not name the stage. 
                TorqueLimited is a pilot choice and may not remove the hazard if the torque path itself fails; T12 and T19 must confirm. Pending user approval.";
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
