package EgasArch_Sysr_Requirement {
    private import RequirementDerivation::*;
    private import ModelingMetadata::*;
    private import ScalarValues::Integer;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Enums::*;
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Common_Catalog_SafetyTargets::*;
    private import EgasArch_Common_Catalog_RequirementTargets::*;
    private import EgasArch_Common_Catalog_EgasStandard::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Shr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Beh_Behavior::*;
    private import EgasArch_Scn_Scenario::*;

    // -------------------------------------------------------------------------
    // Technical Safety Requirements (TSR) - Derived from FSR-01 ~ FSR-07
    // -------------------------------------------------------------------------
    requirement def TorqueComparisonRequirement {
        doc
        /* The L2 monitor shall compare the actual torque with the permissible torque
         * derived from driver demand and report an excess (derived from FSR-06).
         */
        subject ecu : EngineControlUnit;
        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = sg01Asil;
            asilOrigin = AsilOrigin::inherited;
            derivedFrom = "FSR-06";
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440", "EGAS-e441");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-06 (SG-01, EGAS-e83). The requirement is derived in the pilot and the safety values it relies on are pending user approval (OI-07).";
        }
    }

    requirement def ExcessConfirmationRequirement {
        doc
        /* A detected torque excess shall be confirmed before the safe state is entered.
         * The confirmation time is tbd; the latch design is left to the functional layer
         * (derived from FSR-06).
         */
        subject ecu : EngineControlUnit;
        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = sg01Asil;
            asilOrigin = AsilOrigin::inherited;
            derivedFrom = "FSR-06";
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e439", "EGAS-e440", "EGAS-e441");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-06 (SG-01, EGAS-e83). EGAS requires the excess to be detected and confirmed (SReq-06) but gives no confirmation time. Pending user approval (OI-07).";
        }
    }

    requirement def SafeStateEnforcementRequirement {
        doc
        /* On a confirmed safe state request, the L2 reaction shall replace the torque demand
         * with the safe state demand, optically warn the driver (EGAS-e52), and pass the
         * demand to the L2 output within the FTTI, independent of the demanded torque and
         * without passing the L1 control (derived from FSR-06).
         */
        subject ecu : EngineControlUnit;
        attribute stage : SafeStateStage = SafeStateStage::TorqueLimited;
        ref state safeState : SafeState [1..*];
        attribute ftti : DurationQuantity = sg01Ftti;
        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = sg01Asil;
            asilOrigin = AsilOrigin::inherited;
            derivedFrom = "FSR-06";
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e52", "EGAS-e87", "EGAS-e110", "EGAS-e127");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-06 (SG-01, EGAS-e83). The stage and the FTTI follow the safety goal: both the stage and the FTTI (catalog sg01Ftti) are pilotAssumed (OI-07).";
        }
    }

    requirement def ControllerMonitoringRequirement {
        doc
        /* An independent monitoring module (Level 3) shall monitor the function controller
         * by question and answer and, on a wrong answer, trigger reset or irreversible
         * power-output-stage shut-off (FullCutOff) within the FTTI, independent of the L1
         * and L2 functions (derived from FSR-07). The shut-off takes priority over the
         * demand and lower safe-state stages (TorqueLimited, FuelCutOff). The wrong-answer
         * confirmation count (3), Q&A cycle relation, l3Fdti, and l3Frti are pilot
         * assumptions pending approval (OI-23, OI-24, A-19).
         */
        subject ecu : EngineControlUnit;
        attribute stage : SafeStateStage = SafeStateStage::FullCutOff;
        ref state safeState : FullCutOff [1];
        attribute ftti : DurationQuantity = sg01Ftti;
        attribute detectionTime : DurationQuantity = l3Fdti;
        attribute reactionTime : DurationQuantity = l3Frti;
        attribute qnaCycle : DurationQuantity = qnaCycleMax;
        attribute qnaQuestionCount : Integer = qnaQuestionCountMin;
        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = sg01Asil;
            asilOrigin = AsilOrigin::inherited;
            derivedFrom = "FSR-07";
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e111", "EGAS-e117", "EGAS-e118", "EGAS-e119", "EGAS-e120",
                "EGAS-e121", "EGAS-e122", "EGAS-e123", "EGAS-e124", "EGAS-e125",
                "EGAS-e126", "EGAS-e127", "EGAS-e128", "EGAS-e340", "EGAS-e369",
                "EGAS-e383"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-07 (SG-01, EGAS-e83). EGAS requires independent function controller monitoring (SReq-07, FullCutOff); FTTI, l3Fdti, and l3Frti are pilotAssumed candidates (OI-07, OI-23, OI-24, A-19).";
        }
    }

    requirement def PedalSensorFaultDetectionRequirement {
        doc
        /* The ECU shall detect a fault of a pedal value sensor channel (PVS1/PVS2) by
         * plausibility between the redundant channels and report it to the limp-home
         * reaction within FTTI (derived from FSR-01, FSR-03).
         */
        subject ecu : EngineControlUnit;
        attribute ftti : DurationQuantity = sg01Ftti;
        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = sg01Asil;
            asilOrigin = AsilOrigin::inherited;
            derivedFrom = "FSR-01, FSR-03";
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e95", "EGAS-e105", "EGAS-e107", "EGAS-e445");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-01/FSR-03 (SG-01, EGAS-e83). Plausibility checking is required by EGAS (SReq-01, SReq-03); sg01Ftti is pilotAssumed (OI-07).";
        }
    }

    requirement def LimpHomeTorqueLimitRequirement {
        doc
        /* While the pedal fault status is set and the mode channel signals limp home,
         * the L1 control shall limit the torque demand to the limp-home torque limit
         * (TorqueLimited) before the demand reaches the L2 reaction (EGAS 11.1.1;
         * derived from FSR-03).
         */
        subject ecu : EngineControlUnit;
        attribute torqueLimit : TorqueQuantity = limpHomeTorqueLimit;
        attribute stage : SafeStateStage = SafeStateStage::TorqueLimited;
        ref state safeState : TorqueLimited [1];
        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = sg01Asil;
            asilOrigin = AsilOrigin::inherited;
            derivedFrom = "FSR-03";
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e445", "EGAS-e446", "EGAS-e447", "EGAS-e448", "EGAS-e449",
                "EGAS-e450", "EGAS-e451", "EGAS-e452", "EGAS-e453", "EGAS-e454",
                "EGAS-e455", "EGAS-e456", "EGAS-e457", "EGAS-e458", "EGAS-e459",
                "EGAS-e460", "EGAS-e461", "EGAS-e462", "EGAS-e463", "EGAS-e464",
                "EGAS-e465"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-03 (SG-01, EGAS-e83). EGAS gives no numeric limp-home torque limit, so limpHomeTorqueLimit is pilotAssumed (OI-10).";
        }
    }

    requirement def ThrottleSensorFaultDetectionRequirement {
        doc
        /* The L2 monitor shall detect a fault of the throttle position sensor (TPS1/TPS2)
         * by plausibility of the engine sensor data and, once confirmed, send a safe state
         * request to the L2 reaction within FTTI (derived from FSR-02, FSR-03).
         */
        subject ecu : EngineControlUnit;
        attribute ftti : DurationQuantity = sg01Ftti;
        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = sg01Asil;
            asilOrigin = AsilOrigin::inherited;
            derivedFrom = "FSR-02, FSR-03";
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e107", "EGAS-e112", "EGAS-e468");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-02/FSR-03 (SG-01, EGAS-e83). EGAS requires TPS plausibility checks (SReq-02, SReq-03); confirmation timing and sg01Ftti are pilotAssumed (OI-07). Pending user approval.";
        }
    }

    requirement def ExternalTorqueRequestProtectionRequirement {
        doc
        /* The ECU shall check the transmission path and actuality of external ECU
         * torque-increasing requests (e.g., cruise control, ESP, AC, TCU), inhibit faulty
         * or missing requests, and transition to safeState.torqueLimited within the FTTI
         * of SG-01 (derived from FSR-04).
         */
        subject ecu : EngineControlUnit;
        attribute stage : SafeStateStage = SafeStateStage::TorqueLimited;
        ref state safeState : TorqueLimited [1];
        attribute ftti : DurationQuantity = sg01Ftti;
        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = sg01Asil;
            asilOrigin = AsilOrigin::inherited;
            derivedFrom = "FSR-04";
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e51", "EGAS-e108", "EGAS-e148", "EGAS-e494", "EGAS-e495",
                "EGAS-e496", "EGAS-e508", "EGAS-e509"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B and external request inhibition are given by EGAS (SReq-04, 11.1.3, 11.2); sg01Ftti is pilotAssumed (OI-07). Pending user approval.";
        }
    }

    requirement def ActuatorErrorDetectionRequirement {
        doc
        /* The ECU shall detect actuator faults (throttle-valve regulator/clamping/output-stage
         * faults, fuel quantity faults) via plausibility checks and transition to
         * safeState.fuelCutOff (irreversible ICO and currentless throttle actuator) within
         * the FTTI of SG-01 (derived from FSR-05).
         */
        subject ecu : EngineControlUnit;
        attribute stage : SafeStateStage = SafeStateStage::FuelCutOff;
        ref state safeState : FuelCutOff [1];
        attribute ftti : DurationQuantity = sg01Ftti;
        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = sg01Asil;
            asilOrigin = AsilOrigin::inherited;
            derivedFrom = "FSR-05";
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e109", "EGAS-e165", "EGAS-e488", "EGAS-e489", "EGAS-e490",
                "EGAS-e491", "EGAS-e492", "EGAS-e493"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B and irreversible ICO / currentless throttle reaction are given by EGAS (SReq-05, 11.1.2); sg01Ftti is pilotAssumed (OI-07). Pending user approval.";
        }
    }

    // -------------------------------------------------------------------------
    // Nominal & Arbitration System Requirements (Derived from Shr-01 ~ Shr-03, Shr-05)
    // -------------------------------------------------------------------------
    requirement def BrakeOverrideTorqueRequirement {
        doc
        /* The torque arbitration shall give a service brake application priority over
         * accelerator pedal (or cruise control) propulsion demand and limit propulsion
         * torque to a controllable maximum within the intervention response budget,
         * independent of input order (EGAS 10.1.2.4; derived from Shr-05).
         */
        subject egas : EgasSystem;
        attribute responseBudget : DurationQuantity = interventionResponseBudget;
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199", "EGAS-e246", "EGAS-e247");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Aligned with Shr-05 (nominal arbitration requirement). Brake priority is given by EGAS (10.1.2.4); interventionResponseBudget is pilotAssumed. Pending user approval.";
        }
    }

    requirement def TorqueArbitrationPriorityRequirement {
        doc
        /* The torque arbitration shall give safety reactions (safe state, limp home) and
         * brake override priority over nominal driver torque demand.
         */
        subject egas : EgasSystem;
        @SourceRef {
            document = "Legacy SYSR-18";
        }
        @ValueStatus {
            status = ValueStatusKind::project;
            rationale =
                "Derived requirement without a numeric value; the legacy priority levels are not carried over.";
        }
    }

    requirement def TorqueInterventionReductionRequirement {
        doc
        /* On a valid nominal torque reduction request from another ECU, the system shall
         * reduce air, fuel, and ignition commands within the intervention response budget
         * (derived from Shr-02).
         */
        subject egas : EgasSystem;
        attribute responseBudget : DurationQuantity = interventionResponseBudget;
        @SourceRef {
            document = "Legacy SYSR-03";
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "The response budget is the pilotAssumed catalog entry interventionResponseBudget (OI-09).";
        }
    }

    requirement def InterventionReleaseRequirement {
        doc
        /* When the external torque intervention or brake override is released, the system
         * shall return to driver-request torque control (driverDemand; derived from Shr-02, Shr-05).
         */
        subject egas : EgasSystem;
        @SourceRef {
            document = "Legacy SYSR-19";
        }
        @ValueStatus {
            status = ValueStatusKind::project;
            rationale =
                "Derived requirement without a numeric value; the legacy reset timing is not carried over.";
        }
    }

    requirement def PedalOutputResponseRequirement {
        doc
        /* After an accelerator pedal input in normal driving, the system shall output air
         * and fuel commands within the pedal response budget; safety reactions take
         * priority (derived from Shr-03).
         */
        subject egas : EgasSystem;
        attribute responseBudget : DurationQuantity = pedalResponseBudget;
        @SourceRef {
            document = "Legacy SYSR-13";
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "The response budget is the pilotAssumed catalog entry pedalResponseBudget (OI-09); the ride comfort jerk is demoted.";
        }
    }

    requirement def SteadyStateTorqueTrackingRequirement {
        doc
        /* In steady state, the delivered torque shall track the requested torque within
         * the tracking limit (derived from Shr-01).
         */
        subject egas : EgasSystem;
        attribute trackingLimit : PercentQuantity = steadyStateTrackingLimit;
        @SourceRef {
            document = "Legacy SHR-02-1";
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "The tracking limit is the pilotAssumed catalog entry steadyStateTrackingLimit (OI-09).";
        }
    }

    // -------------------------------------------------------------------------
    // System Requirement Usages
    // -------------------------------------------------------------------------
    requirement sysrTorqueComparison : TorqueComparisonRequirement;
    requirement sysrExcessConfirmation : ExcessConfirmationRequirement;
    requirement sysrSafeStateEnforcement : SafeStateEnforcementRequirement;
    requirement sysrControllerMonitoring : ControllerMonitoringRequirement;
    requirement sysrPedalSensorFaultDetection : PedalSensorFaultDetectionRequirement;
    requirement sysrLimpHomeTorqueLimit : LimpHomeTorqueLimitRequirement;
    requirement sysrThrottleSensorFaultDetection : ThrottleSensorFaultDetectionRequirement;
    requirement sysrExternalTorqueRequestProtection : ExternalTorqueRequestProtectionRequirement;
    requirement sysrActuatorErrorDetection : ActuatorErrorDetectionRequirement;

    requirement sysrBrakeOverrideTorque : BrakeOverrideTorqueRequirement;
    requirement sysrArbitrationPriority : TorqueArbitrationPriorityRequirement;
    requirement sysrInterventionReduction : TorqueInterventionReductionRequirement;
    requirement sysrInterventionRelease : InterventionReleaseRequirement;
    requirement sysrPedalOutputResponse : PedalOutputResponseRequirement;
    requirement sysrSteadyStateTracking : SteadyStateTorqueTrackingRequirement;

    // -------------------------------------------------------------------------
    // Derivation Traceability: Nominal SHRs (03_1) -> Nominal SYSRs
    // -------------------------------------------------------------------------
    #derivation connection steadyStateTrackingFromShr01 {
        end #original requirement ::> SteadyStatePrecisionRequirement;
        end #derive requirement ::> sysrSteadyStateTracking;
    }
    #derivation connection interventionReductionFromShr02 {
        end #original requirement ::> TorqueInterventionRequirement;
        end #derive requirement ::> sysrInterventionReduction;
    }
    #derivation connection interventionReleaseFromShr02 {
        end #original requirement ::> TorqueInterventionRequirement;
        end #derive requirement ::> sysrInterventionRelease;
    }
    #derivation connection pedalOutputResponseFromShr03 {
        end #original requirement ::> PedalResponseRequirement;
        end #derive requirement ::> sysrPedalOutputResponse;
    }
    #derivation connection arbitrationPriorityFromShr03 {
        end #original requirement ::> PedalResponseRequirement;
        end #derive requirement ::> sysrArbitrationPriority;
    }
    #derivation connection brakeOverrideFromShr05 {
        end #original requirement ::> BrakeOverrideRequirement;
        end #derive requirement ::> sysrBrakeOverrideTorque;
    }
    #derivation connection arbitrationPriorityFromShr05 {
        end #original requirement ::> BrakeOverrideRequirement;
        end #derive requirement ::> sysrArbitrationPriority;
    }
    #derivation connection interventionReleaseFromShr05 {
        end #original requirement ::> BrakeOverrideRequirement;
        end #derive requirement ::> sysrInterventionRelease;
    }

    // -------------------------------------------------------------------------
    // Derivation Traceability: FSRs (03_2: FSR-01 ~ FSR-07) -> TSRs
    // -------------------------------------------------------------------------
    #derivation connection pedalSensorFaultFromFsr01 {
        end #original requirement ::> fsr01_PedalSensorPlausibility;
        end #derive requirement ::> sysrPedalSensorFaultDetection;
    }
    #derivation connection throttleFaultFromFsr02 {
        end #original requirement ::> fsr02_ThrottleSensorPlausibility;
        end #derive requirement ::> sysrThrottleSensorFaultDetection;
    }
    #derivation connection pedalSensorFaultFromFsr03 {
        end #original requirement ::> fsr03_SensorSystemFaultDetection;
        end #derive requirement ::> sysrPedalSensorFaultDetection;
    }
    #derivation connection limpHomeLimitFromFsr03 {
        end #original requirement ::> fsr03_SensorSystemFaultDetection;
        end #derive requirement ::> sysrLimpHomeTorqueLimit;
    }
    #derivation connection throttleFaultFromFsr03 {
        end #original requirement ::> fsr03_SensorSystemFaultDetection;
        end #derive requirement ::> sysrThrottleSensorFaultDetection;
    }
    #derivation connection externalRequestProtectionFromFsr04 {
        end #original requirement ::> fsr04_ExternalTorqueRequestProtection;
        end #derive requirement ::> sysrExternalTorqueRequestProtection;
    }
    #derivation connection actuatorErrorDetectionFromFsr05 {
        end #original requirement ::> fsr05_ActuatorErrorDetection;
        end #derive requirement ::> sysrActuatorErrorDetection;
    }
    #derivation connection torqueComparisonFromFsr06 {
        end #original requirement ::> fsr06_TorqueExcessSafeState;
        end #derive requirement ::> sysrTorqueComparison;
    }
    #derivation connection excessConfirmationFromFsr06 {
        end #original requirement ::> fsr06_TorqueExcessSafeState;
        end #derive requirement ::> sysrExcessConfirmation;
    }
    #derivation connection safeStateEnforcementFromFsr06 {
        end #original requirement ::> fsr06_TorqueExcessSafeState;
        end #derive requirement ::> sysrSafeStateEnforcement;
    }
    #derivation connection controllerMonitoringFromFsr07 {
        end #original requirement ::> fsr07_FunctionControllerMonitoring;
        end #derive requirement ::> sysrControllerMonitoring;
    }

    // -------------------------------------------------------------------------
    // Refinement Traceability: Behavior (03_4) -> SYSRs
    // -------------------------------------------------------------------------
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
            sysrSteadyStateTracking;

    // -------------------------------------------------------------------------
    // Refinement Traceability: Scenarios / Use Cases (03_3) -> SYSRs
    // -------------------------------------------------------------------------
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
            sysrPedalSensorFaultDetection,
            sysrLimpHomeTorqueLimit,
            sysrThrottleSensorFaultDetection,
            sysrActuatorErrorDetection,
            sysrControllerMonitoring;

    #refinement dependency ucCommonRefinesSafeStateEnforcement
        from transitionToSafeState
        to sysrSafeStateEnforcement;
} // package EgasArch_Sysr_Requirement