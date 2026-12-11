package EgasArch_Safety_Goal {
    private import RequirementDerivation::*;
    private import FunctionalSafetySemanticLibrary::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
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
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e83";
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
    }

    #sg requirement <sg01> UnintendedAccelerationGoal {
        doc
        /* Prevent unintended acceleration of the vehicle (EGAS safety goal SZ-01); ASIL and FTTI come from Catalog_SafetyTargets. */
        frame concern unintendedAcceleration;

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
