package EgasArch_Sysr_Requirement {
    private import RequirementDerivation::*;
    private import ModelingMetadata::*;
    private import Metaobjects::SemanticMetadata;
    private import SysML::*;
    private import ScalarValues::*;
    private import FunctionalSafetySemanticLibrary::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Metadata::SourceRef;
    private import EgasArch_Common_Catalog_SafetyTargets::*;
    private import EgasArch_Common_Catalog_RequirementTargets::*;
    private import EgasArch_Common_Catalog_EgasStandard::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Shr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Beh_Behavior::*;
    private import EgasArch_Scn_Scenario::*;

    // =========================================================================
    // Nominal System Requirement Semantic Metadata (#syr)
    // =========================================================================
    abstract requirement def SystemRequirement;
    abstract requirement systemRequirement : SystemRequirement [*];
    metadata def <syr> SystemRequirementMetadata :> SemanticMetadata {
        :> annotatedElement : SysML::RequirementUsage;
        :>> baseType = systemRequirement meta SysML::Usage;
    }

    // =========================================================================
    // Reusable Formal Requirement Templates
    // (Pattern: Sensmetry Advent of SysML v2 Lesson 23 - assume/require + templates)
    // =========================================================================
    requirement def ResponseTimeRequirementTemplate :> SystemRequirement {
        doc
        /* Template: under {preconditionActive}, {measuredResponseTime} shall not
         * exceed {maxResponseTime}.
         */
        attribute preconditionActive : Boolean;
        attribute measuredResponseTime : DurationQuantity;
        attribute maxResponseTime : DurationQuantity;

        assume constraint {
            preconditionActive
        }
        require constraint {
            measuredResponseTime <= maxResponseTime
        }
    }

    // FttiSafetyReactionRequirementTemplate is imported from FunctionalSafetySemanticLibrary::TimingAndTemplates

    // =========================================================================
    // Technical Safety Requirements (TSR Usages) - Derived from FSR-01 ~ FSR-07
    // =========================================================================
    #tsr requirement <'SYSR-01'> sysrTorqueComparison {
        doc
        /* Whenever {estimatedActualTorque} exceeds {permissibleTorque}, the L2 monitor
         * shall set {excessReported} to true.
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
        /* The L2 monitor shall issue {safeStateRequested} only when {excessConfirmed} is true. */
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
        /* When {faultPresent} holds, the L2 reaction shall achieve {faultDetected} and
         * {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti},
         * while ensuring {opticalWarningIssued} (EGAS-e52) and {independentOfL1}.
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
        /* When {faultPresent} holds, Level 3 monitoring shall achieve {faultDetected},
         * {safeStateEntered} into {safeState}, and {independentOfL1L2} with
         * {measuredFdti} <= {maxFdti}, {measuredFrti} <= {maxFrti},
         * {measuredFdti} + {measuredFrti} <= {ftti}, {measuredQnaCycle} <= {maxQnaCycle},
         * and {configuredQuestionCount} >= {minQuestionCount}.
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
        /* When a pedal sensor channel fault {faultPresent} occurs on PVS1/PVS2, the ECU
         * shall achieve {faultDetected} via channel plausibility and {safeStateEntered}
         * into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}.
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
        /* Under {limitConditionActive} (pedal fault status set and limp-home mode in
         * {safeState}), L1 control shall limit {deliveredTorque} so that
         * {deliveredTorque} <= {maxPermissibleTorque} (EGAS 11.1.1).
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
        /* When a throttle position sensor fault {faultPresent} occurs on TPS1/TPS2, the L2
         * monitor shall achieve {faultDetected} via engine sensor plausibility and
         * {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}.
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
        /* When a faulty or missing external torque-increasing request {faultPresent} occurs,
         * the ECU shall achieve {faultDetected}, ensure {faultyRequestInhibited}, and reach
         * {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}.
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
        /* When an actuator fault {faultPresent} (throttle regulator/clamping/output-stage
         * or fuel quantity error) occurs, the ECU shall achieve {faultDetected}, enforce
         * {irreversibleIcoActive} and {throttleCurrentless}, and reach {safeStateEntered}
         * into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}.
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
        /* Under {preconditionActive} (moving vehicle with overlapping brake and propulsion
         * demand), torque arbitration shall ensure {brakePriorityOrderIndependent} and
         * {propulsionLimited} with {measuredResponseTime} <= {maxResponseTime} (EGAS 10.1.2.4).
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
        /* Whenever {safetyOrBrakeActive} holds, torque arbitration shall ensure
         * {driverDemandOverridden} so that safety reactions and brake override take
         * priority over nominal driver torque demand.
         */
        subject egas :> egasContext.egas;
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
        /* Under {preconditionActive} (valid nominal external ECU torque reduction request),
         * the system shall ensure {propulsionCommandsReduced} (air, fuel, ignition) with
         * {measuredResponseTime} <= {maxResponseTime}.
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
        /* Whenever {interventionReleased} holds after external intervention or brake
         * override, the system shall ensure {returnedToDriverDemand} to resume
         * normalDriving.driverDemand.
         */
        subject egas :> egasContext.egas;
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
        /* Under {preconditionActive} (accelerator pedal input in normal driving), the
         * system shall output air and fuel commands within
         * {measuredResponseTime} <= {maxResponseTime} while {safetyReactionsTakePriority} holds.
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
        /* Under {inSteadyState}, the delivered torque tracking error {measuredError}
         * shall not exceed {maxError}.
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
        /* The accelerator pedal assembly shall ensure {dualChannelPvsProvided} and
         * {plausibilityCheckable} hold for PVS1/PVS2 signals (EGAS SReq-01).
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
        /* For gasoline air-measured systems, the throttle valve assembly shall ensure
         * {dualChannelTpsProvided} and {plausibilityCheckable} hold for TPS1/TPS2
         * position feedback (EGAS SReq-02).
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
        /* When a brake switch or cruise control lever sensor fault {faultPresent} occurs,
         * the ECU shall achieve {faultDetected} via plausibility checks, enforce
         * {cruiseControlSwitchedOff}, and reach {safeStateEntered} into {safeState}
         * within {measuredFdti} + {measuredFrti} <= {ftti} (EGAS SReq-03).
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
        /* Whenever {terminal15Off} occurs, the ECU shall ensure {independentSafeEngineStop}
         * and {offStateEntered} hold independently of L1 control (EGAS SReq-06).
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
        /* When a programming integrity or power-supply fault {faultPresent} occurs, the
         * ECU safety concept shall achieve {faultDetected}, enforce {bootBlockOrShutoffActive},
         * and reach {safeStateEntered} into {safeState} within
         * {measuredFdti} + {measuredFrti} <= {ftti} (EGAS SReq-06).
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
        /* When a higher-severity fault {faultPresent} (actuator cut-off fault or controller
         * integrity fault) occurs while already in a lower safe state, the ECU shall achieve
         * {faultDetected}, ensure {monotonicEscalationEnforced}, and reach {safeStateEntered}
         * into {safeState} within {measuredFdti} + {measuredFrti} <= {ftti}.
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
