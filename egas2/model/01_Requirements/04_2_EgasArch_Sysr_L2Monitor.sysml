package EgasArch_Sysr_L2Monitor {
    private import RequirementDerivation::*;
    private import ScalarValues::*;
    private import FunctionalSafetySemanticLibrary::*;
    private import EgasArch_Common_Units::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SPES2020SemanticLibrary::EngineeringMatrix::AbstractionLayer;
    private import EgasArch_Common_Catalog_SafetyTargets::sg01Ftti;
    private import EgasArch_Lwb_Logical::logicalEgasWb;
    private import EgasArch_Ctx_Context::TorqueLimited;
    private import EgasArch_Ctx_Context::FuelCutOff;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Sysr_Requirement::*;

    // =========================================================================
    // SPES 2020 Abstraction Layer 1 (SUD: l2Monitor inside EngineControlUnit)
    // Uses #tsr & FttiSafetyReactionRequirementTemplate from
    // FunctionalSafetySemanticLibrary and declares named #derivation
    // connections inside each SUD requirement usage.
    // =========================================================================
    #tsr requirement <'SUD-L2-01'> sudTorqueComparison {
        doc
        /* Whenever {estimatedActualTorque} exceeds {permissibleTorque} derived from pedal
         * position, the L2 monitor shall set {excessJudged} to true.
         */
        subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
        :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
        :>> asil = AsilLevel::B;
        attribute estimatedActualTorque : TorqueQuantity;
        attribute permissibleTorque : TorqueQuantity;
        attribute excessJudged : Boolean;

        assume constraint {
            estimatedActualTorque > permissibleTorque
        }
        require constraint {
            excessJudged
        }

        #derivation connection sudL201FromSysr01 {
            end #original requirement ::> sysrTorqueComparison;
            end #derive requirement ::> sudTorqueComparison;
        }

        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440", "EGAS-e441");
        }
    }

    #tsr requirement <'SUD-L2-02'> sudExcessConfirmation {
        doc
        /* Whenever {excessJudged} holds, the L2 monitor shall assert {excessConfirmed}
         * when {elapsedExcessDuration} >= {confirmationTime} (catalog candidate
         * sudConfirmationTime, part of p1Fdti), and {safeStateRequested} shall only be
         * issued when {excessConfirmed} is true.
         */
        subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
        :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
        :>> asil = AsilLevel::B;
        attribute excessJudged : Boolean;
        attribute elapsedExcessDuration : DurationQuantity;
        attribute confirmationTime : DurationQuantity;
        attribute excessConfirmed : Boolean;
        attribute safeStateRequested : Boolean;

        assume constraint {
            excessJudged
        }
        require constraint {
            (elapsedExcessDuration >= confirmationTime implies excessConfirmed) and
            (safeStateRequested implies excessConfirmed)
        }

        #derivation connection sudL202FromSysr02 {
            end #original requirement ::> sysrExcessConfirmation;
            end #derive requirement ::> sudExcessConfirmation;
        }

        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e439", "EGAS-e440", "EGAS-e441");
        }
    }

    #tsr requirement <'SUD-L2-03'> sudSafeStateEnforcement : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a confirmed L2 fault {faultPresent} occurs, the L2 reaction path shall
         * achieve {faultDetected} and {safeStateEntered} into {safeState} within
         * {measuredFdti} + {measuredFrti} <= {ftti}, while ensuring
         * {opticalWarningIssued} (EGAS-e52) and {independentOfL1}.
         */
        subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
        :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
        :>> asil = AsilLevel::B;
        attribute :>> ftti = sg01Ftti;
        attribute opticalWarningIssued : Boolean;
        attribute independentOfL1 : Boolean;

        require constraint {
            opticalWarningIssued and independentOfL1
        }

        #derivation connection sudL203FromSysr03 {
            end #original requirement ::> sysrSafeStateEnforcement;
            end #derive requirement ::> sudSafeStateEnforcement;
        }

        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e52", "EGAS-e87", "EGAS-e110", "EGAS-e127");
        }
    }

    #tsr requirement <'SUD-L2-04'> sudThrottleSensorFaultDetection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a TPS1/TPS2 fault {faultPresent} occurs, the L2 monitor shall ensure
         * {tpsChannelsPlausibilityChecked}, achieve {faultDetected}, and reach
         * {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}.
         */
        subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
        :>> functionalSafetyRequirement = (
            fsr02_ThrottleSensorPlausibility, fsr03_SensorSystemFaultDetection
        );
        :>> asil = AsilLevel::B;
        attribute :>> ftti = sg01Ftti;
        attribute tpsChannelsPlausibilityChecked : Boolean;

        require constraint {
            tpsChannelsPlausibilityChecked
        }

        #derivation connection sudL204FromSysr07 {
            end #original requirement ::> sysrThrottleSensorFaultDetection;
            end #derive requirement ::> sudThrottleSensorFaultDetection;
        }

        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e107", "EGAS-e112", "EGAS-e468");
        }
    }

    #tsr requirement <'SUD-L2-05'> sudExternalTorqueRequestProtection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a faulty or missing external ECU torque-increasing request {faultPresent}
         * occurs, the L2 monitor shall ensure {transmissionPathAndActualityChecked} and
         * {faultyRequestInhibited}, achieve {faultDetected}, and reach {safeStateEntered}
         * into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}.
         */
        subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
        :>> functionalSafetyRequirement = fsr04_ExternalTorqueRequestProtection;
        :>> asil = AsilLevel::B;
        ref state :>> safeState [1] : TorqueLimited;
        attribute :>> ftti = sg01Ftti;
        attribute transmissionPathAndActualityChecked : Boolean;
        attribute faultyRequestInhibited : Boolean;

        require constraint {
            transmissionPathAndActualityChecked and faultyRequestInhibited
        }

        #derivation connection sudL205FromSysr08 {
            end #original requirement ::> sysrExternalTorqueRequestProtection;
            end #derive requirement ::> sudExternalTorqueRequestProtection;
        }

        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e51", "EGAS-e108", "EGAS-e148", "EGAS-e494", "EGAS-e495", "EGAS-e496",
                "EGAS-e508", "EGAS-e509"
            );
        }
    }

    #tsr requirement <'SUD-L2-06'> sudActuatorErrorDetection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a throttle-valve or fuel-quantity actuator fault {faultPresent} occurs,
         * the L2 monitor shall achieve {faultDetected}, enforce {irreversibleIcoActive}
         * and {throttleCurrentless}, and reach {safeStateEntered} into {safeState} within
         * {measuredFdti} + {measuredFrti} <= {ftti}.
         */
        subject l2Monitor :> logicalEgasWb.ecu.l2Monitor;
        :>> functionalSafetyRequirement = fsr05_ActuatorErrorDetection;
        :>> asil = AsilLevel::B;
        ref state :>> safeState [1] : FuelCutOff;
        attribute :>> ftti = sg01Ftti;
        attribute irreversibleIcoActive : Boolean;
        attribute throttleCurrentless : Boolean;

        require constraint {
            irreversibleIcoActive and throttleCurrentless
        }

        #derivation connection sudL206FromSysr09 {
            end #original requirement ::> sysrActuatorErrorDetection;
            end #derive requirement ::> sudActuatorErrorDetection;
        }

        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e109", "EGAS-e165", "EGAS-e488", "EGAS-e489", "EGAS-e490", "EGAS-e491",
                "EGAS-e492", "EGAS-e493"
            );
        }
    }
} // package EgasArch_Sysr_L2Monitor
