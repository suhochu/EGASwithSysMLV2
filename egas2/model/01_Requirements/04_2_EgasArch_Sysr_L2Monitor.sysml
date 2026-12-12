package EgasArch_Sysr_L2Monitor {
    doc
    /* What: SPES 2020 Abstraction Layer 1 Technical Safety Requirements (SUD-L2-01 through
     *       SUD-L2-06) allocated specifically to the Level 2 Functional Monitoring subsystem
     *       (logicalEgasWb.ecu.l2Monitor) as the System Under Development (SUD).
     * Why: Demonstrates SPES 2020 vertical granularity refinement from Layer-0 ECU requirements
     *      (SYSR-01..03, SYSR-07..09) down to Layer-1 subsystem requirements for the independent
     *      Level 2 monitor, isolating its safety contract before internal L2 logical design.
     * Traceability:
     *   - Upstream: Derived from EgasArch_Sysr_Requirement (SYSR-01, SYSR-02, SYSR-03, SYSR-07,
     *               SYSR-08, SYSR-09) via #derivation connections; linked to EgasArch_Shr_Fsr
     *               (FSR-02..06) and EGAS v6.0 normative items via @SourceRef.
     *   - Downstream: Satisfied by EgasArch_Lwb_L2Monitor (03_Logical/03) and verified in
     *                 EgasArch_Verification (05_2).
     * Tooling: Annotated with @AbstractionLayer { layer = 1; } and #tsr / FttiSafetyReactionRequirementTemplate
     *          so SPES 2020 engineering-matrix queries and requirement-coverage reasoners can
     *          distinguish Layer-0 system TSRs from Layer-1 SUD TSRs.
     * Limitations: Covers only the Level 2 Functional Monitor SUD; Level 1 control and Level 3
     *              controller monitoring are not expanded into Layer-1 SUD requirement packages.
     */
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
        /* What: Whenever {estimatedActualTorque} exceeds {permissibleTorque} derived from pedal
         *       position, the L2 monitor shall set {excessJudged} to true.
         * Why: Refines SYSR-01 onto the l2Monitor SUD boundary, isolating continuous torque-excess
         *      judgment from downstream debounce and reaction logic.
         * Links: Derived from SYSR-01 (sysrTorqueComparison) and linked to FSR-06 (ASIL B);
         *        subject is logicalEgasWb.ecu.l2Monitor (@AbstractionLayer 1); satisfied by
         *        EgasArch_Lwb_L2Monitor torque comparison sub-components.
         * Limitations: Models the instantaneous comparison decision only; torque estimation physics
         *              and tolerance margins are realized in logical/Simulink models.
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
        /* What: Whenever {excessJudged} holds, the L2 monitor shall assert {excessConfirmed}
         *       when {elapsedExcessDuration} >= {confirmationTime} (catalog candidate
         *       sudConfirmationTime, part of p1Fdti), and {safeStateRequested} shall only be
         *       issued when {excessConfirmed} is true.
         * Why: Refines SYSR-02 by adding the explicit debounce duration constraint on l2Monitor,
         *      balancing immunity to transient spikes against the FDTI detection budget.
         * Links: Derived from SYSR-02 (sysrExcessConfirmation) and linked to FSR-06 (ASIL B);
         *        subject is logicalEgasWb.ecu.l2Monitor (@AbstractionLayer 1).
         * Limitations: confirmationTime is left as an unbound requirement attribute here rather
         *              than hard-bound to sudConfirmationTime so calibration trade-offs remain flexible.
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
        /* What: When a confirmed L2 fault {faultPresent} occurs, the L2 reaction path shall
         *       achieve {faultDetected} and {safeStateEntered} into {safeState} within
         *       {measuredFdti} + {measuredFrti} <= {ftti}, while ensuring
         *       {opticalWarningIssued} (EGAS-e52) and {independentOfL1}.
         * Why: Refines SYSR-03 onto l2Monitor, guaranteeing that Level 2 reaction commands
         *      override Level 1, issue optical driver warning, and complete within SG-01 FTTI.
         * Links: Derived from SYSR-03 (sysrSafeStateEnforcement) and linked to FSR-06 (ASIL B,
         *        ftti = sg01Ftti); subject is logicalEgasWb.ecu.l2Monitor (@AbstractionLayer 1).
         * Tooling: Specializes FttiSafetyReactionRequirementTemplate for automated FTTI checks.
         * Limitations: Captures L1/L2 independence as a Boolean attribute; physical isolation and
         *              hardware shut-off paths are verified in the Deployment/Physical layer.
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
        /* What: When a TPS1/TPS2 fault {faultPresent} occurs, the L2 monitor shall ensure
         *       {tpsChannelsPlausibilityChecked}, achieve {faultDetected}, and reach
         *       {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}.
         * Why: Refines SYSR-07 onto l2Monitor, making explicit that Level 2 independently performs
         *      dual-channel throttle-sensor plausibility verification within the SG-01 FTTI.
         * Links: Derived from SYSR-07 (sysrThrottleSensorFaultDetection) and linked to FSR-02
         *        and FSR-03 (ASIL B, ftti = sg01Ftti); subject is logicalEgasWb.ecu.l2Monitor.
         * Limitations: Abstracts sensor-channel voltage/slope tolerances into a Boolean check predicate.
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
        /* What: When a faulty or missing external ECU torque-increasing request {faultPresent}
         *       occurs, the L2 monitor shall ensure {transmissionPathAndActualityChecked} and
         *       {faultyRequestInhibited}, achieve {faultDetected}, and reach {safeStateEntered}
         *       into {safeState} (TorqueLimited) within {measuredFdti} + {measuredFrti} <= {ftti}.
         * Why: Refines SYSR-08 onto l2Monitor, explicitly assigning transmission-path/actuality
         *      checking and request inhibition to the independent Level 2 monitor.
         * Links: Derived from SYSR-08 (sysrExternalTorqueRequestProtection) and linked to FSR-04
         *        (ASIL B, ftti = sg01Ftti); subject is logicalEgasWb.ecu.l2Monitor.
         * Limitations: Does not specify concrete E2E CRC/counter polynomials or bus timeout values.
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
        /* What: When a throttle-valve or fuel-quantity actuator fault {faultPresent} occurs,
         *       the L2 monitor shall achieve {faultDetected}, enforce {irreversibleIcoActive}
         *       and {throttleCurrentless}, and reach {safeStateEntered} into {safeState}
         *       (FuelCutOff) within {measuredFdti} + {measuredFrti} <= {ftti}.
         * Why: Refines SYSR-09 onto l2Monitor, binding independent actuator fault detection and
         *      Stage 2 propulsion cut-off enforcement to the Level 2 SUD boundary.
         * Links: Derived from SYSR-09 (sysrActuatorErrorDetection) and linked to FSR-05
         *        (ASIL B, ftti = sg01Ftti); subject is logicalEgasWb.ecu.l2Monitor.
         * Limitations: Represents irreversible ICO and throttle de-energization as Boolean
         *              requirements; physical actuator shut-off paths are modeled in 04_Physical.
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
