package EgasArch_Sysr_Requirement {
    doc
    /* What: Complete system-level Technical Safety Requirements (#tsr: SYSR-01..09, SYSR-16..21)
     *       and Nominal/Arbitration System Requirements (#syr: SYSR-10..15) for the EGAS system,
     *       with formal assume/require constraints and refinement links from behavior and scenarios.
     * Why: Translates concept-level FSRs and SHRs into verifiable, machine-checkable system
     *      requirements bound to quantitative catalog targets (FTTI, response budgets, torque
     *      limits, Q&A timing) and EGAS v6.0 normative items.
     * Traceability:
     *   - Upstream: Derived from EgasArch_Shr_Fsr (FSR-01..07) and EgasArch_Shr_Requirement
     *               (Shr-01..03, Shr-05) via #derivation connections; refined by EgasArch_Beh_Behavior
     *               (l2Behavior) and EgasArch_Scn_Scenario (UC_Common, UC1..UC5).
     *   - Downstream: Decomposed into Layer-1 SUD requirements in EgasArch_Sysr_L2Monitor (SUD-L2-01..06),
     *                 satisfied by functional/logical/physical architecture elements (02..04 layers),
     *                 and verified in EgasArch_Verification (05_2).
     * Tooling: Uses FttiSafetyReactionRequirementTemplate and ResponseTimeRequirementTemplate so
     *          constraint solvers and verification scripts can evaluate timing and Boolean invariants
     *          uniformly across all 21 SYSRs.
     * Limitations: Operates at SPES Abstraction Layer 0 (system/ECU boundary); internal Level 2
     *              subsystem details are further refined in 04_2_EgasArch_Sysr_L2Monitor, and
     *              process requirement Shr-04 intentionally has no runtime SYSR.
     */
    private import RequirementDerivation::*;
    private import ModelingMetadata::*;
    private import ScalarValues::*;
    private import FunctionalSafetySemanticLibrary::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SystemArchitectureSemanticLibrary::Requirements::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Catalog_SafetyTargets::*;
    private import EgasArch_Common_Catalog_RequirementTargets::*;
    private import EgasArch_Common_Catalog_EgasStandard::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Shr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Beh_Behavior::*;
    private import EgasArch_Scn_Scenario::*;

    // #syr and ResponseTimeRequirementTemplate are imported from SystemArchitectureSemanticLibrary::Requirements
    // #tsr and FttiSafetyReactionRequirementTemplate are imported from FunctionalSafetySemanticLibrary

    // =========================================================================
    // Technical Safety Requirements (TSR Usages) - Derived from FSR-01 ~ FSR-07
    // =========================================================================
    #tsr requirement <'SYSR-01'> sysrTorqueComparison {
        doc
        /* What: Whenever {estimatedActualTorque} exceeds {permissibleTorque}, the L2 monitor
         *       shall set {excessReported} to true.
         * Why: Establishes the fundamental Level 2 continuous torque comparison rule needed to
         *      detect impermissible driving torque before unintended acceleration occurs.
         * Links: Derived from FSR-06 (ASIL B); subject is egasContext.egas.ecu; refined by
         *        l2Behavior and UC5; decomposed into SUD-L2-01 (sudTorqueComparison).
         * Limitations: Expresses the instantaneous comparison predicate only; debounce duration
         *              and measurement tolerance margins are handled in SYSR-02 / SUD-L2-02 and
         *              logical torque-calculation models.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
        :>> asil = AsilLevel::B;
        attribute estimatedActualTorque : TorqueQuantity;
        attribute permissibleTorque : TorqueQuantity;
        attribute excessReported : Boolean;

        assume constraint {
            estimatedActualTorque > permissibleTorque
        }
        require constraint {
            excessReported
        }

        #derivation connection sysr01FromFsr06 {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrTorqueComparison;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440", "EGAS-e441");
        }
    }

    #tsr requirement <'SYSR-02'> sysrExcessConfirmation {
        doc
        /* What: The L2 monitor shall issue {safeStateRequested} only when {excessConfirmed} is true.
         * Why: Prevents spurious safe-state activations from transient torque spikes while ensuring
         *      that every safe-state request is backed by a confirmed fault condition.
         * Links: Derived from FSR-06 (ASIL B); subject is egasContext.egas.ecu; refined by
         *        l2Behavior and UC5; decomposed into SUD-L2-02 (sudExcessConfirmation).
         * Limitations: Specifies the gating invariant (safeStateRequested -> excessConfirmed) at
         *              system level; explicit confirmation-time duration is introduced in SUD-L2-02.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
        :>> asil = AsilLevel::B;
        attribute excessConfirmed : Boolean;
        attribute safeStateRequested : Boolean;

        assume constraint {
            safeStateRequested
        }
        require constraint {
            excessConfirmed
        }

        #derivation connection sysr02FromFsr06 {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrExcessConfirmation;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e439", "EGAS-e440", "EGAS-e441");
        }
    }

    #tsr requirement <'SYSR-03'> sysrSafeStateEnforcement : FttiSafetyReactionRequirementTemplate {
        doc
        /* What: When {faultPresent} holds, the L2 reaction shall achieve {faultDetected} and
         *       {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti},
         *       while ensuring {opticalWarningIssued} (EGAS-e52) and {independentOfL1}.
         * Why: Guarantees that Level 2 safety reactions override Level 1 propulsion control
         *      independently, notify the driver optically, and complete within SG-01 FTTI.
         * Links: Derived from FSR-06 (ASIL B, ftti = sg01Ftti); refined by l2Behavior, UC4, UC5,
         *        and UC_Common; decomposed into SUD-L2-03 (sudSafeStateEnforcement).
         * Tooling: Specializes FttiSafetyReactionRequirementTemplate for automated FDTI+FRTI<=FTTI checks.
         * Limitations: Captures independence as a Boolean attribute (independentOfL1); freedom-from-
         *              interference mechanisms (memory/timing partitioning) are realized in 04_Physical.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
        :>> asil = AsilLevel::B;
        attribute :>> ftti = sg01Ftti;
        attribute opticalWarningIssued : Boolean;
        attribute independentOfL1 : Boolean;

        require constraint {
            opticalWarningIssued and independentOfL1
        }

        #derivation connection sysr03FromFsr06 {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrSafeStateEnforcement;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e52", "EGAS-e87", "EGAS-e110", "EGAS-e127");
        }
    }

    #tsr requirement <'SYSR-04'> sysrControllerMonitoring : FttiSafetyReactionRequirementTemplate {
        doc
        /* What: When {faultPresent} holds, Level 3 monitoring shall achieve {faultDetected},
         *       {safeStateEntered} into {safeState} (FullCutOff), and {independentOfL1L2} with
         *       {measuredFdti} <= {maxFdti}, {measuredFrti} <= {maxFrti},
         *       {measuredFdti} + {measuredFrti} <= {ftti}, {measuredQnaCycle} <= {maxQnaCycle},
         *       and {configuredQuestionCount} >= {minQuestionCount}.
         * Why: Enforces independent Level 3 supervision of the function controller using EGAS
         *      question-and-answer (Q&A) timing and question-pool bounds so main-MCU failures
         *      trigger hardware-independent FullCutOff within FTTI.
         * Links: Derived from FSR-07 (ASIL B); binds l3Fdti, l3Frti, qnaCycleMax, and
         *        qnaQuestionCountMin from catalog packages; refined by l2Behavior and UC5.
         * Tooling: Evaluates five quantitative/Boolean constraints alongside inherited FTTI check.
         * Limitations: Does not specify Q&A cryptographic/arithmetic response algorithms or SPI
         *              framing details, which are allocated to hardware/software design.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = fsr07_FunctionControllerMonitoring;
        :>> asil = AsilLevel::B;
        ref state :>> safeState [1] : FullCutOff;
        attribute :>> ftti = sg01Ftti;
        attribute maxFdti : DurationQuantity = l3Fdti;
        attribute maxFrti : DurationQuantity = l3Frti;
        attribute measuredQnaCycle : DurationQuantity;
        attribute maxQnaCycle : DurationQuantity = qnaCycleMax;
        attribute configuredQuestionCount : Integer;
        attribute minQuestionCount : Integer = qnaQuestionCountMin;
        attribute independentOfL1L2 : Boolean;

        require constraint {
            independentOfL1L2 and
            measuredFdti <= maxFdti and
            measuredFrti <= maxFrti and
            measuredQnaCycle <= maxQnaCycle and
            configuredQuestionCount >= minQuestionCount
        }

        #derivation connection sysr04FromFsr07 {
            end #original requirement ::> fsr07_FunctionControllerMonitoring;
            end #derive requirement ::> sysrControllerMonitoring;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e111", "EGAS-e117", "EGAS-e118", "EGAS-e119", "EGAS-e120", "EGAS-e121",
                "EGAS-e122", "EGAS-e123", "EGAS-e124", "EGAS-e125", "EGAS-e126", "EGAS-e127",
                "EGAS-e128", "EGAS-e340", "EGAS-e369", "EGAS-e383"
            );
        }
    }

    #tsr requirement <'SYSR-05'> sysrPedalSensorFaultDetection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* What: When a pedal sensor channel fault {faultPresent} occurs on PVS1/PVS2, the ECU
         *       shall achieve {faultDetected} via channel plausibility and {safeStateEntered}
         *       into {safeState} (TorqueLimited) within {measuredFdti} + {measuredFrti} <= {ftti}.
         * Why: Ensures dual-channel accelerator pedal discrepancies are detected and contained
         *      in limp-home mode before erroneous driver demand causes unintended acceleration.
         * Links: Derived from FSR-01 and FSR-03 (ASIL B, ftti = sg01Ftti); refined by l2Behavior
         *        and UC5; complemented by SYSR-06 (torque limit) and SYSR-16 (redundant channels).
         * Limitations: Does not prescribe exact ADC voltage-ratio tolerance bands or short-to-battery
         *              diagnostic thresholds.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = (
            fsr01_PedalSensorPlausibility, fsr03_SensorSystemFaultDetection
        );
        :>> asil = AsilLevel::B;
        ref state :>> safeState [1] : TorqueLimited;
        attribute :>> ftti = sg01Ftti;

        #derivation connection sysr05FromFsr01 {
            end #original requirement ::> fsr01_PedalSensorPlausibility;
            end #derive requirement ::> sysrPedalSensorFaultDetection;
        }
        #derivation connection sysr05FromFsr03 {
            end #original requirement ::> fsr03_SensorSystemFaultDetection;
            end #derive requirement ::> sysrPedalSensorFaultDetection;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e95", "EGAS-e105", "EGAS-e107", "EGAS-e445");
        }
    }

    #tsr requirement <'SYSR-06'> sysrLimpHomeTorqueLimit {
        doc
        /* What: Under {limitConditionActive} (pedal fault status set and limp-home mode in
         *       {safeState}), L1 control shall limit {deliveredTorque} so that
         *       {deliveredTorque} <= {maxPermissibleTorque} (EGAS 11.1.1).
         * Why: Bounds vehicle propulsion during degraded pedal operation so the driver retains
         *      controllability while moving the vehicle to a safe location.
         * Links: Derived from FSR-03 (ASIL B); binds limpHomeTorqueLimit from RequirementTargets
         *        catalog; safeState is TorqueLimited; refined by l2Behavior and UC5.
         * Limitations: Applies a single scalar torque ceiling (maxPermissibleTorque); engine-speed
         *              or gear-dependent limp-home maps are deferred to calibration/Simulink models.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = fsr03_SensorSystemFaultDetection;
        :>> asil = AsilLevel::B;
        attribute limitConditionActive : Boolean;
        attribute deliveredTorque : TorqueQuantity;
        attribute maxPermissibleTorque : TorqueQuantity = limpHomeTorqueLimit;
        ref state :>> safeState [1] : TorqueLimited;

        assume constraint {
            limitConditionActive
        }
        require constraint {
            deliveredTorque <= maxPermissibleTorque
        }

        #derivation connection sysr06FromFsr03 {
            end #original requirement ::> fsr03_SensorSystemFaultDetection;
            end #derive requirement ::> sysrLimpHomeTorqueLimit;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e445", "EGAS-e446", "EGAS-e447", "EGAS-e448", "EGAS-e449", "EGAS-e450",
                "EGAS-e451", "EGAS-e452", "EGAS-e453", "EGAS-e454", "EGAS-e455", "EGAS-e456",
                "EGAS-e457", "EGAS-e458", "EGAS-e459", "EGAS-e460", "EGAS-e461", "EGAS-e462",
                "EGAS-e463", "EGAS-e464", "EGAS-e465"
            );
        }
    }

    #tsr requirement <'SYSR-07'> sysrThrottleSensorFaultDetection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* What: When a throttle position sensor fault {faultPresent} occurs on TPS1/TPS2, the L2
         *       monitor shall achieve {faultDetected} via engine sensor plausibility and
         *       {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}.
         * Why: Ensures loss of trustworthy throttle feedback is detected rapidly so actual air-charge
         *      and torque estimation cannot silently diverge from physical engine output.
         * Links: Derived from FSR-02 and FSR-03 (ASIL B, ftti = sg01Ftti); refined by l2Behavior
         *        and UC5; decomposed into SUD-L2-04 (sudThrottleSensorFaultDetection).
         * Limitations: Leaves specific safe-state stage selection (TorqueLimited vs. FuelCutOff)
         *              dependent on single- vs. dual-channel failure severity in downstream models.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = (
            fsr02_ThrottleSensorPlausibility, fsr03_SensorSystemFaultDetection
        );
        :>> asil = AsilLevel::B;
        attribute :>> ftti = sg01Ftti;

        #derivation connection sysr07FromFsr02 {
            end #original requirement ::> fsr02_ThrottleSensorPlausibility;
            end #derive requirement ::> sysrThrottleSensorFaultDetection;
        }
        #derivation connection sysr07FromFsr03 {
            end #original requirement ::> fsr03_SensorSystemFaultDetection;
            end #derive requirement ::> sysrThrottleSensorFaultDetection;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e107", "EGAS-e112", "EGAS-e468");
        }
    }

    #tsr requirement <'SYSR-08'> sysrExternalTorqueRequestProtection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* What: When a faulty or missing external torque-increasing request {faultPresent} occurs,
         *       the ECU shall achieve {faultDetected}, ensure {faultyRequestInhibited}, and reach
         *       {safeStateEntered} into {safeState} (TorqueLimited) within
         *       {measuredFdti} + {measuredFrti} <= {ftti}.
         * Why: Protects the EGAS torque path from corrupted or stale bus commands originated by
         *      external ECUs (ESP, TCU, CC, AC) while preserving safe vehicle controllability.
         * Links: Derived from FSR-04 (ASIL B, ftti = sg01Ftti); refined by l2Behavior and UC4;
         *        decomposed into SUD-L2-05 (sudExternalTorqueRequestProtection).
         * Limitations: Represents bus-integrity verification via Boolean flags; CAN/FlexRay E2E
         *              protocol parameters are specified at the communication/SW architecture level.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = fsr04_ExternalTorqueRequestProtection;
        :>> asil = AsilLevel::B;
        ref state :>> safeState [1] : TorqueLimited;
        attribute :>> ftti = sg01Ftti;
        attribute faultyRequestInhibited : Boolean;

        require constraint {
            faultyRequestInhibited
        }

        #derivation connection sysr08FromFsr04 {
            end #original requirement ::> fsr04_ExternalTorqueRequestProtection;
            end #derive requirement ::> sysrExternalTorqueRequestProtection;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e51", "EGAS-e108", "EGAS-e148", "EGAS-e494", "EGAS-e495", "EGAS-e496",
                "EGAS-e508", "EGAS-e509"
            );
        }
    }

    #tsr requirement <'SYSR-09'> sysrActuatorErrorDetection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* What: When an actuator fault {faultPresent} (throttle regulator/clamping/output-stage
         *       or fuel quantity error) occurs, the ECU shall achieve {faultDetected}, enforce
         *       {irreversibleIcoActive} and {throttleCurrentless}, and reach {safeStateEntered}
         *       into {safeState} (FuelCutOff) within {measuredFdti} + {measuredFrti} <= {ftti}.
         * Why: Guarantees immediate propulsion shut-off when mechanical or electrical actuator
         *      control is compromised, preventing runaway engine torque.
         * Links: Derived from FSR-05 (ASIL B, ftti = sg01Ftti); refined by l2Behavior and UC5;
         *        decomposed into SUD-L2-06 (sudActuatorErrorDetection).
         * Limitations: Abstracts specific throttle-spring return dynamics and cylinder-cut patterns
         *              into Boolean enforcement predicates.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = fsr05_ActuatorErrorDetection;
        :>> asil = AsilLevel::B;
        ref state :>> safeState [1] : FuelCutOff;
        attribute :>> ftti = sg01Ftti;
        attribute irreversibleIcoActive : Boolean;
        attribute throttleCurrentless : Boolean;

        require constraint {
            irreversibleIcoActive and throttleCurrentless
        }

        #derivation connection sysr09FromFsr05 {
            end #original requirement ::> fsr05_ActuatorErrorDetection;
            end #derive requirement ::> sysrActuatorErrorDetection;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e109", "EGAS-e165", "EGAS-e488", "EGAS-e489", "EGAS-e490", "EGAS-e491",
                "EGAS-e492", "EGAS-e493"
            );
        }
    }

    // =========================================================================
    // Nominal & Arbitration System Requirements (SYSR Usages) - From Shr-01~03, 05
    // (Note: Shr-04 is a process compliance requirement and has no runtime SYSR.)
    // =========================================================================
    #syr requirement <'SYSR-10'> sysrBrakeOverrideTorque : ResponseTimeRequirementTemplate {
        doc
        /* What: Under {preconditionActive} (moving vehicle with overlapping brake and propulsion
         *       demand), torque arbitration shall ensure {brakePriorityOrderIndependent} and
         *       {propulsionLimited} with {measuredResponseTime} <= {maxResponseTime} (EGAS 10.1.2.4).
         * Why: Guarantees deterministic brake override regardless of whether brake or accelerator
         *      was depressed first, fulfilling nominal drivability-safety arbitration (Shr-05).
         * Links: Derived from BrakeOverrideRequirement (Shr-05); binds interventionResponseBudget;
         *        refined by l2Behavior and UC2 (overrideTorqueOnBrake).
         * Tooling: Specializes ResponseTimeRequirementTemplate for uniform latency checking.
         * Limitations: Does not encode the exact vehicle-speed activation threshold or hill-start
         *              exception logic.
         */
        subject egas :> egasContext.egas;
        attribute :>> maxResponseTime = interventionResponseBudget;
        attribute brakePriorityOrderIndependent : Boolean;
        attribute propulsionLimited : Boolean;

        require constraint {
            brakePriorityOrderIndependent and propulsionLimited
        }

        #derivation connection sysr10FromShr05 {
            end #original requirement ::> BrakeOverrideRequirement;
            end #derive requirement ::> sysrBrakeOverrideTorque;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199", "EGAS-e246", "EGAS-e247");
        }
    }

    #syr requirement <'SYSR-11'> sysrArbitrationPriority {
        doc
        /* What: Whenever {safetyOrBrakeActive} holds, torque arbitration shall ensure
         *       {driverDemandOverridden} so that safety reactions and brake override take
         *       priority over nominal driver torque demand.
         * Why: Resolves conflicting torque requests by establishing a strict priority hierarchy
         *      where safety and braking always dominate nominal accelerator input.
         * Links: Derived from PedalResponseRequirement (Shr-03) and BrakeOverrideRequirement (Shr-05);
         *        refined by l2Behavior, UC2, and UC3.
         * Limitations: Expresses a binary override rule; multi-source arbitration precedence among
         *              concurrent external ECUs (e.g., ESP vs. TCU) is handled in functional design.
         */
        subject ecu :> egasContext.egas.ecu;
        attribute safetyOrBrakeActive : Boolean;
        attribute driverDemandOverridden : Boolean;

        assume constraint {
            safetyOrBrakeActive
        }
        require constraint {
            driverDemandOverridden
        }

        #derivation connection sysr11FromShr03 {
            end #original requirement ::> PedalResponseRequirement;
            end #derive requirement ::> sysrArbitrationPriority;
        }
        #derivation connection sysr11FromShr05 {
            end #original requirement ::> BrakeOverrideRequirement;
            end #derive requirement ::> sysrArbitrationPriority;
        }

        @SourceRef {
            document = "Legacy SYSR-18";
        }
    }

    #syr requirement <'SYSR-12'> sysrInterventionReduction : ResponseTimeRequirementTemplate {
        doc
        /* What: Under {preconditionActive} (valid nominal external ECU torque reduction request),
         *       the system shall ensure {propulsionCommandsReduced} (air, fuel, ignition) with
         *       {measuredResponseTime} <= {maxResponseTime}.
         * Why: Enables chassis and powertrain stability controllers (ESP, TCU, AC) to reduce
         *      engine torque rapidly when vehicle dynamics demand it.
         * Links: Derived from TorqueInterventionRequirement (Shr-02); binds interventionResponseBudget;
         *        refined by l2Behavior and UC3 (handleExternalTorqueIntervention).
         * Limitations: Does not split fast-path (ignition retard/fuel cut) vs. slow-path (air charge)
         *              response budgets.
         */
        subject egas :> egasContext.egas;
        attribute :>> maxResponseTime = interventionResponseBudget;
        attribute propulsionCommandsReduced : Boolean;

        require constraint {
            propulsionCommandsReduced
        }

        #derivation connection sysr12FromShr02 {
            end #original requirement ::> TorqueInterventionRequirement;
            end #derive requirement ::> sysrInterventionReduction;
        }

        @SourceRef {
            document = "Legacy SYSR-03";
        }
    }

    #syr requirement <'SYSR-13'> sysrInterventionRelease {
        doc
        /* What: Whenever {interventionReleased} holds after external intervention or brake
         *       override, the system shall ensure {returnedToDriverDemand} to resume
         *       normalDriving.driverDemand.
         * Why: Ensures smooth, predictable recovery of normal driver throttle control once
         *      temporary nominal interventions conclude.
         * Links: Derived from TorqueInterventionRequirement (Shr-02) and BrakeOverrideRequirement
         *        (Shr-05); refined by l2Behavior, UC2, and UC3.
         * Limitations: Does not specify torque ramp-in rate limits for drivability comfort.
         */
        subject ecu :> egasContext.egas.ecu;
        attribute interventionReleased : Boolean;
        attribute returnedToDriverDemand : Boolean;

        assume constraint {
            interventionReleased
        }
        require constraint {
            returnedToDriverDemand
        }

        #derivation connection sysr13FromShr02 {
            end #original requirement ::> TorqueInterventionRequirement;
            end #derive requirement ::> sysrInterventionRelease;
        }
        #derivation connection sysr13FromShr05 {
            end #original requirement ::> BrakeOverrideRequirement;
            end #derive requirement ::> sysrInterventionRelease;
        }

        @SourceRef {
            document = "Legacy SYSR-19";
        }
    }

    #syr requirement <'SYSR-14'> sysrPedalOutputResponse : ResponseTimeRequirementTemplate {
        doc
        /* What: Under {preconditionActive} (accelerator pedal input in normal driving), the
         *       system shall output air and fuel commands within
         *       {measuredResponseTime} <= {maxResponseTime} while {safetyReactionsTakePriority} holds.
         * Why: Guarantees crisp nominal drivability response (pedalResponseBudget) without ever
         *      compromising the priority of safety reactions.
         * Links: Derived from PedalResponseRequirement (Shr-03); binds pedalResponseBudget;
         *        refined by l2Behavior and UC1 (deliverDriverTorque).
         * Limitations: Bounds ECU output latency to actuators; mechanical intake-manifold filling
         *              and combustion lag are outside the ECU boundary budget.
         */
        subject egas :> egasContext.egas;
        attribute :>> maxResponseTime = pedalResponseBudget;
        attribute safetyReactionsTakePriority : Boolean;

        require constraint {
            safetyReactionsTakePriority
        }

        #derivation connection sysr14FromShr03 {
            end #original requirement ::> PedalResponseRequirement;
            end #derive requirement ::> sysrPedalOutputResponse;
        }

        @SourceRef {
            document = "Legacy SYSR-13";
        }
    }

    #syr requirement <'SYSR-15'> sysrSteadyStateTracking {
        doc
        /* What: Under {inSteadyState}, the delivered torque tracking error {measuredError}
         *       shall not exceed {maxError}.
         * Why: Ensures accurate steady-state propulsion delivery matching driver intent across
         *      operating points (Shr-01).
         * Links: Derived from SteadyStatePrecisionRequirement (Shr-01); binds steadyStateTrackingLimit
         *        from RequirementTargets catalog; refined by l2Behavior and UC1.
         * Limitations: Applies to steady-state operating points only; transient overshoot and
         *              emissions-constrained torque deviations are excluded.
         */
        subject egas :> egasContext.egas;
        attribute inSteadyState : Boolean;
        attribute measuredError : PercentQuantity;
        attribute maxError : PercentQuantity = steadyStateTrackingLimit;

        assume constraint {
            inSteadyState
        }
        require constraint {
            measuredError <= maxError
        }

        #derivation connection sysr15FromShr01 {
            end #original requirement ::> SteadyStatePrecisionRequirement;
            end #derive requirement ::> sysrSteadyStateTracking;
        }

        @SourceRef {
            document = "Legacy SHR-02-1";
        }
    }

    // =========================================================================
    // Additional Gap-Closure TSR Usages (Identified from 03_2 FSRs & 03_4 Behavior)
    // =========================================================================
    #tsr requirement <'SYSR-16'> sysrPedalRedundantSignals {
        doc
        /* What: The accelerator pedal assembly shall ensure {dualChannelPvsProvided} and
         *       {plausibilityCheckable} hold for PVS1/PVS2 signals (EGAS SReq-01).
         * Why: Closes the hardware-interface requirement on the pedal assembly itself so ECU
         *      plausibility checks (SYSR-05) have independent dual-channel inputs.
         * Links: Derived from FSR-01 (ASIL B); subject is egasContext.egas.accelerationPedal;
         *        refined by l2Behavior and UC5.
         * Limitations: Expresses redundancy structurally as Boolean invariants; sensor supply
         *              independence and wiring-harness separation are handled in physical design.
         */
        subject pedal :> egasContext.egas.accelerationPedal;
        :>> functionalSafetyRequirement = fsr01_PedalSensorPlausibility;
        :>> asil = AsilLevel::B;
        attribute dualChannelPvsProvided : Boolean;
        attribute plausibilityCheckable : Boolean;

        require constraint {
            dualChannelPvsProvided and plausibilityCheckable
        }

        #derivation connection sysr16FromFsr01 {
            end #original requirement ::> fsr01_PedalSensorPlausibility;
            end #derive requirement ::> sysrPedalRedundantSignals;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e95", "EGAS-e105");
        }
    }

    #tsr requirement <'SYSR-17'> sysrThrottleRedundantSignals {
        doc
        /* What: For gasoline air-measured systems, the throttle valve assembly shall ensure
         *       {dualChannelTpsProvided} and {plausibilityCheckable} hold for TPS1/TPS2
         *       position feedback (EGAS SReq-02).
         * Why: Provides the redundant throttle-position signals required by ECU/L2 plausibility
         *      monitoring (SYSR-07, SUD-L2-04) to detect throttle sensor drift or failure.
         * Links: Derived from FSR-02 (ASIL B); subject is egasContext.egas.throttleValve;
         *        refined by l2Behavior and UC5.
         * Limitations: Applies to air-measured gasoline throttle assemblies; mechanical spring-return
         *              characteristics are addressed separately under actuator safety.
         */
        subject throttle :> egasContext.egas.throttleValve;
        :>> functionalSafetyRequirement = fsr02_ThrottleSensorPlausibility;
        :>> asil = AsilLevel::B;
        attribute dualChannelTpsProvided : Boolean;
        attribute plausibilityCheckable : Boolean;

        require constraint {
            dualChannelTpsProvided and plausibilityCheckable
        }

        #derivation connection sysr17FromFsr02 {
            end #original requirement ::> fsr02_ThrottleSensorPlausibility;
            end #derive requirement ::> sysrThrottleRedundantSignals;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e112");
        }
    }

    #tsr requirement <'SYSR-18'> sysrBrakeAndCruiseSensorFaultDetection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* What: When a brake switch or cruise control lever sensor fault {faultPresent} occurs,
         *       the ECU shall achieve {faultDetected} via plausibility checks, enforce
         *       {cruiseControlSwitchedOff}, and reach {safeStateEntered} into {safeState}
         *       (TorqueLimited) within {measuredFdti} + {measuredFrti} <= {ftti} (EGAS SReq-03).
         * Why: Prevents undetected brake-switch failure (which would defeat brake override) or
         *      stuck cruise-lever inputs from causing sustained unintended acceleration.
         * Links: Derived from FSR-03 (ASIL B, ftti = sg01Ftti); refined by l2Behavior and UC5.
         * Limitations: Combines brake-switch (BLS/BTS) and cruise-lever plausibility under one TSR;
         *              per-switch debounce and rational-check rules are left to software design.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = fsr03_SensorSystemFaultDetection;
        :>> asil = AsilLevel::B;
        ref state :>> safeState [1] : TorqueLimited;
        attribute :>> ftti = sg01Ftti;
        attribute cruiseControlSwitchedOff : Boolean;

        require constraint {
            cruiseControlSwitchedOff
        }

        #derivation connection sysr18FromFsr03 {
            end #original requirement ::> fsr03_SensorSystemFaultDetection;
            end #derive requirement ::> sysrBrakeAndCruiseSensorFaultDetection;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e107", "EGAS-e504", "EGAS-e505", "EGAS-e506");
        }
    }

    #tsr requirement <'SYSR-19'> sysrIgnitionOffSafeEngineStop {
        doc
        /* What: Whenever {terminal15Off} occurs, the ECU shall ensure {independentSafeEngineStop}
         *       and {offStateEntered} hold independently of L1 control (EGAS SReq-06).
         * Why: Guarantees the driver can always terminate propulsion by switching off ignition
         *      (Terminal 15), even if Level 1 software is frozen or malfunctioning.
         * Links: Derived from FSR-06 (ASIL B); subject is egasContext.egas.ecu; refined by
         *        l2Behavior (stopFromNormalDriving, stopFromSafeState).
         * Limitations: Does not specify maximum engine run-on duration after T15=off or power-relay
         *              de-energization timing.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
        :>> asil = AsilLevel::B;
        attribute terminal15Off : Boolean;
        attribute independentSafeEngineStop : Boolean;
        attribute offStateEntered : Boolean;

        assume constraint {
            terminal15Off
        }
        require constraint {
            independentSafeEngineStop and offStateEntered
        }

        #derivation connection sysr19FromFsr06 {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrIgnitionOffSafeEngineStop;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e497", "EGAS-e502", "EGAS-e503");
        }
    }

    #tsr requirement <'SYSR-20'> sysrPowerAndProgrammingMonitoring
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* What: When a programming integrity or power-supply fault {faultPresent} occurs, the
         *       ECU safety concept shall achieve {faultDetected}, enforce {bootBlockOrShutoffActive},
         *       and reach {safeStateEntered} into {safeState} within
         *       {measuredFdti} + {measuredFrti} <= {ftti} (EGAS SReq-06).
         * Why: Prevents corrupted flash/calibration images or out-of-range supply voltages from
         *      producing erratic propulsion control or bypassing Level 2 monitoring.
         * Links: Derived from FSR-06 (ASIL B, ftti = sg01Ftti); refined by l2Behavior and UC5.
         * Limitations: Abstracts specific voltage-supervisor thresholds (OV/UV) and CRC/signature
         *              boot-block verification algorithms.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = fsr06_TorqueExcessSafeState;
        :>> asil = AsilLevel::B;
        attribute :>> ftti = sg01Ftti;
        attribute bootBlockOrShutoffActive : Boolean;

        require constraint {
            bootBlockOrShutoffActive
        }

        #derivation connection sysr20FromFsr06 {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrPowerAndProgrammingMonitoring;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e498", "EGAS-e499", "EGAS-e500", "EGAS-e501");
        }
    }

    #tsr requirement <'SYSR-21'> sysrSafeStateEscalation : FttiSafetyReactionRequirementTemplate {
        doc
        /* What: When a higher-severity fault {faultPresent} (actuator cut-off fault or controller
         *       integrity fault) occurs while already in a lower safe state, the ECU shall achieve
         *       {faultDetected}, ensure {monotonicEscalationEnforced}, and reach {safeStateEntered}
         *       into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}.
         * Why: Guarantees defense-in-depth under multiple-point or cascading faults so the system
         *      always escalates monotonically (TorqueLimited -> FuelCutOff -> FullCutOff) and never
         *      relaxes into a less restrictive state during the same driving cycle.
         * Links: Derived from FSR-05, FSR-06, and FSR-07 (ASIL B, ftti = sg01Ftti); refined by
         *        l2Behavior (escalateToFuelCutOff, escalateTorqueLimitedToFullCutOff,
         *        escalateToFullCutOff), UC5, and UC_Common.
         * Limitations: Enforces monotonicity as a Boolean predicate; explicit state-transition
         *              reachability is verified against EgasBehavior and Logical_Behavior state machines.
         */
        subject ecu :> egasContext.egas.ecu;
        :>> functionalSafetyRequirement = (
            fsr05_ActuatorErrorDetection, fsr06_TorqueExcessSafeState,
            fsr07_FunctionControllerMonitoring
        );
        :>> asil = AsilLevel::B;
        attribute :>> ftti = sg01Ftti;
        attribute monotonicEscalationEnforced : Boolean;

        require constraint {
            monotonicEscalationEnforced
        }

        #derivation connection sysr21FromFsr05 {
            end #original requirement ::> fsr05_ActuatorErrorDetection;
            end #derive requirement ::> sysrSafeStateEscalation;
        }
        #derivation connection sysr21FromFsr06 {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrSafeStateEscalation;
        }
        #derivation connection sysr21FromFsr07 {
            end #original requirement ::> fsr07_FunctionControllerMonitoring;
            end #derive requirement ::> sysrSafeStateEscalation;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e87", "EGAS-e109", "EGAS-e110", "EGAS-e111", "EGAS-e127");
        }
    }

    // =========================================================================
    // Refinement Traceability: Behavior (03_4) & Scenarios (03_3) -> SYSRs
    // =========================================================================
    #refinement dependency behaviorRefinesSysr
        from l2Behavior
        to
            sysrTorqueComparison,
            sysrExcessConfirmation,
            sysrSafeStateEnforcement,
            sysrControllerMonitoring,
            sysrPedalSensorFaultDetection,
            sysrLimpHomeTorqueLimit,
            sysrThrottleSensorFaultDetection,
            sysrExternalTorqueRequestProtection,
            sysrActuatorErrorDetection,
            sysrBrakeOverrideTorque,
            sysrArbitrationPriority,
            sysrInterventionReduction,
            sysrInterventionRelease,
            sysrPedalOutputResponse,
            sysrSteadyStateTracking,
            sysrPedalRedundantSignals,
            sysrThrottleRedundantSignals,
            sysrBrakeAndCruiseSensorFaultDetection,
            sysrIgnitionOffSafeEngineStop,
            sysrPowerAndProgrammingMonitoring,
            sysrSafeStateEscalation;

    #refinement dependency uc1RefinesNominalDeliverySysrs
        from deliverDriverTorque
        to sysrSteadyStateTracking, sysrPedalOutputResponse;

    #refinement dependency uc2RefinesBrakeOverrideSysrs
        from overrideTorqueOnBrake
        to sysrBrakeOverrideTorque, sysrArbitrationPriority, sysrInterventionRelease;

    #refinement dependency uc3RefinesExternalInterventionSysrs
        from handleExternalTorqueIntervention
        to sysrInterventionReduction, sysrInterventionRelease, sysrArbitrationPriority;

    #refinement dependency uc4RefinesExternalFaultSysrs
        from protectExternalTorqueRequest
        to sysrExternalTorqueRequestProtection, sysrSafeStateEnforcement;

    #refinement dependency uc5RefinesMonitoringSysrs
        from monitorAndProtectTorque
        to
            sysrTorqueComparison,
            sysrExcessConfirmation,
            sysrSafeStateEnforcement,
            sysrPedalRedundantSignals,
            sysrThrottleRedundantSignals,
            sysrPedalSensorFaultDetection,
            sysrLimpHomeTorqueLimit,
            sysrThrottleSensorFaultDetection,
            sysrBrakeAndCruiseSensorFaultDetection,
            sysrActuatorErrorDetection,
            sysrPowerAndProgrammingMonitoring,
            sysrSafeStateEscalation,
            sysrControllerMonitoring;

    #refinement dependency ucCommonRefinesSafeStateEnforcement
        from transitionToSafeState
        to sysrSafeStateEnforcement, sysrSafeStateEscalation;
} // package EgasArch_Sysr_Requirement
