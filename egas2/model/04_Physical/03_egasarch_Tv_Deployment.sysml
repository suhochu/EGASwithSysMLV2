package EgasArch_Tv_Deployment {
    doc
    /* SPES 2020 Technical Viewpoint - Viewpoint Mapping & Physical SM Deployment
     * (Section 7.3 Mapping between Viewpoints).
     * Allocates LV logical components and channels onto TV execution tasks, physical
     * hardware nodes, and communication resources; tags all physical elements with
     * their End-to-End Safety Mechanism IDs (SM-01 ~ SM-05); and closes the Reasoner
     * verification chain for CCF/FFI independence.
     */
    private import Allocations::*;
    private import ModelingMetadata::*;
    private import Parts::Part;
    private import Ports::Port;
    private import EgasArch_Common_Enums::*;
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Common_Faults::*;
    private import EgasArch_Lwb_Logical::*;
    private import EgasArch_Lwb_L2Monitor::l2MonitorSud;
    private import EgasArch_Tv_Hardware::*;
    private import EgasArch_Tv_Tasks::*;
    private import EgasArch_Lwb_Logical::*;

    // =========================================================================
    // 1. Logical Component -> Execution Task Allocations
    // =========================================================================
    allocation deployLc01ToTask : Allocation
        allocate logicalEgasWb.ecu.l1InputDiagnostics to l1ControlTask;
    allocation deployLc02ToTask : Allocation allocate logicalEgasWb.ecu.l1Control to l1ControlTask;
    allocation deployLc03ToTask : Allocation allocate logicalEgasWb.ecu.l2Monitor to l2MonitorTask;
    allocation deploySudL2ToTask : Allocation allocate l2MonitorSud to l2MonitorTask;
    allocation deployLc04ToTask : Allocation
        allocate logicalEgasWb.ecu.l2Reaction to l2ReactionOutputTask;
    allocation deployLc05ToTask : Allocation
        allocate logicalEgasWb.ecu.l2Output to l2ReactionOutputTask;
    allocation deployLc06ToTask : Allocation allocate logicalEgasWb.ecu.l3Monitor to l3QnaTask;

    // =========================================================================
    // 2. Execution Task & Subsystem LC -> Physical Hardware Allocations
    // =========================================================================
    allocation deployL1TaskToMcu : Allocation allocate l1ControlTask to technicalEgasPlatform.mcu;
    allocation deployL2MTaskToMcu : Allocation allocate l2MonitorTask to technicalEgasPlatform.mcu;
    allocation deployL2RTaskToMcu : Allocation
        allocate l2ReactionOutputTask to technicalEgasPlatform.mcu;
    allocation deployL3TaskToAsic : Allocation allocate l3QnaTask to technicalEgasPlatform.l3Asic;

    allocation deployOutputStageToHw : Allocation
        allocate logicalEgasWb.ecu.l2Output to technicalEgasPlatform.powerStage;
    allocation deployPedalLcToHw : Allocation
        allocate logicalEgasWb.accelerationPedal to technicalEgasPlatform.pedalHw;
    allocation deployThrottleLcToHw : Allocation
        allocate logicalEgasWb.throttleValve to technicalEgasPlatform.throttleHw;

    // =========================================================================
    // 3. Logical Channel -> Physical Communication Resource Allocations
    // =========================================================================
    allocation mapL3QnaToSpi : Allocation
        allocate logicalEgasWb.ecu.l3QnaChannel to technicalEgasPlatform.spiQnaBus;
    allocation mapL3ShutOffToHardwired : Allocation
        allocate logicalEgasWb.ecu.l3ShutOffChannel to technicalEgasPlatform.l3ShutOffLine;
    allocation mapL2IcoToHardwired : Allocation
        allocate logicalEgasWb.ecu.reactIcoToOutChannel to technicalEgasPlatform.l2IcoLine;
    allocation mapTpsFeedbackToAdc : Allocation
        allocate logicalEgasWb.ecu.tpsFeedbackTapChannel to technicalEgasPlatform.tpsAnalogBus;
    allocation mapExternalRequestToCan : Allocation
        allocate logicalEgasWb.ecu.torqueIntervention to technicalEgasPlatform.vehicleCanBus;

    // =========================================================================
    // 4. Physical-Level Safety Mechanism Tagging (ISO 26262: SM-01 ~ SM-05)
    // Maps each LV LogicalSafetyMechanism to all physical HW nodes, physical buses,
    // and execution tasks realizing that chain (FMEDA / System Composer SSOT).
    // =========================================================================
    occurrence def PhysicalSafetyMechanismDeployment {
        ref logicalSm : LogicalSafetyMechanism [1];
        ref part hardwareNodes : Part [1..*];
        ref physicalPorts : Port [0..*];
        ref physicalChannels : CommunicationResource [1..*];
        ref action executionTasks : ExecutionTask [1..*];
    }

    occurrence <'PSM-01'> psm01_PedalPlausibilityLimpHome : PhysicalSafetyMechanismDeployment {
        ref :>> logicalSm = lsm01_PedalPlausibilityLimpHome;
        ref part <'SM-01-HW'> :>> hardwareNodes = (
            technicalEgasPlatform.pedalHw, technicalEgasPlatform.mcu,
        );
        ref <'SM-01-CH'> :>> physicalChannels = technicalEgasPlatform.pvsAnalogBus;
        ref action <'SM-01-TK'> :>> executionTasks = l1ControlTask;
        @SafetyMechanism {
            kind = MechanismKind::plausibility;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::hwElement;
            abstractionLevel = SmAbstractionLevel::deployment;
            monitoringLevel = MonitoringLevel::L1;
            targetFaults = FaultModeKind::pvsChannelDeviation;
        }

        #refinement dependency LSM01toPSM01
            from psm01_PedalPlausibilityLimpHome
            to lsm01_PedalPlausibilityLimpHome;
    }

    occurrence <'PSM-02'> psm02_TorqueMonitoringSafeState : PhysicalSafetyMechanismDeployment {
        ref :>> logicalSm = lsm02_TorqueMonitoringSafeState;
        ref part <'SM-02-HW'> :>> hardwareNodes = (
            technicalEgasPlatform.mcu, technicalEgasPlatform.powerStage,
        );
        ref <'SM-02-PT'> :>> physicalPorts = technicalEgasPlatform.engineSensorIn;
        ref <'SM-02-CH'> :>> physicalChannels = (
            technicalEgasPlatform.pvsAnalogBus, technicalEgasPlatform.engineSensorBus,
            technicalEgasPlatform.mcuToPowerStageCtrl,
        );
        ref action <'SM-02-TK'> :>> executionTasks = (l2MonitorTask, l2ReactionOutputTask,);
        @SafetyMechanism {
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::hwElement;
            abstractionLevel = SmAbstractionLevel::deployment;
            monitoringLevel = MonitoringLevel::L2;
            targetFaults = FaultModeKind::torqueExcess;
        }

        #refinement dependency LSM02toPSM02
            from psm02_TorqueMonitoringSafeState
            to lsm02_TorqueMonitoringSafeState;
    }

    occurrence <'PSM-03'> psm03_ThrottleActuatorIcoEscalation : PhysicalSafetyMechanismDeployment {
        ref :>> logicalSm = lsm03_ThrottleActuatorIcoEscalation;
        ref part <'SM-03-HW'> :>> hardwareNodes = (
            technicalEgasPlatform.throttleHw, technicalEgasPlatform.mcu,
            technicalEgasPlatform.powerStage,
        );
        ref <'SM-03-PT'> :>> physicalPorts = technicalEgasPlatform.fuelInjectorOut;
        ref <'SM-03-CH'> :>> physicalChannels = (
            technicalEgasPlatform.tpsAnalogBus, technicalEgasPlatform.l2IcoLine,
            technicalEgasPlatform.powerStageToThrottle, technicalEgasPlatform.fuelInjectorDrive,
        );
        ref action <'SM-03-TK'> :>> executionTasks = (l2MonitorTask, l2ReactionOutputTask,);
        @SafetyMechanism {
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::hwElement;
            abstractionLevel = SmAbstractionLevel::deployment;
            monitoringLevel = MonitoringLevel::L2;
            targetFaults = (
                FaultModeKind::tpsPlausibilityDrift, FaultModeKind::throttleActuatorStuck,
            );
        }

        #refinement dependency LSM03toPSM03
            from psm03_ThrottleActuatorIcoEscalation
            to lsm03_ThrottleActuatorIcoEscalation;
    }

    occurrence <'PSM-04'> psm04_ExternalAndInputProtection : PhysicalSafetyMechanismDeployment {
        ref :>> logicalSm = lsm04_ExternalAndInputProtection;
        ref part <'SM-04-HW'> :>> hardwareNodes = technicalEgasPlatform.mcu;
        ref <'SM-04-PT'> :>> physicalPorts = technicalEgasPlatform.vehicleCanIn;
        ref <'SM-04-CH'> :>> physicalChannels = technicalEgasPlatform.vehicleCanBus;
        ref action <'SM-04-TK'> :>> executionTasks = (
            l1ControlTask, l2MonitorTask, l2ReactionOutputTask,
        );
        @SafetyMechanism {
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::hwElement;
            abstractionLevel = SmAbstractionLevel::deployment;
            monitoringLevel = MonitoringLevel::L2;
            targetFaults = FaultModeKind::externalCanFault;
        }

        #refinement dependency LSM04toPSM04
            from psm04_ExternalAndInputProtection
            to lsm04_ExternalAndInputProtection;
    }

    occurrence <'PSM-05'> psm05_L3ControllerMonitoringShutOff : PhysicalSafetyMechanismDeployment {
        ref :>> logicalSm = lsm05_L3ControllerMonitoringShutOff;
        ref part <'SM-05-HW'> :>> hardwareNodes = (
            technicalEgasPlatform.l3Asic, technicalEgasPlatform.mcu,
            technicalEgasPlatform.powerStage,
        );
        ref <'SM-05-PT'> :>> physicalPorts = technicalEgasPlatform.fuelInjectorOut;
        ref <'SM-05-CH'> :>> physicalChannels = (
            technicalEgasPlatform.spiQnaBus, technicalEgasPlatform.l3ShutOffLine,
            technicalEgasPlatform.fuelInjectorDrive,
        );
        ref action <'SM-05-TK'> :>> executionTasks = (l3QnaTask, l1ControlTask,);
        @SafetyMechanism {
            kind = MechanismKind::questionAnswer;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::hwElement;
            abstractionLevel = SmAbstractionLevel::deployment;
            monitoringLevel = MonitoringLevel::L3;
            targetFaults = FaultModeKind::controllerIntegrityFault;
        }

        #refinement dependency LSM05toPSM05
            from psm05_L3ControllerMonitoringShutOff
            to lsm05_L3ControllerMonitoringShutOff;
    }

    // =========================================================================
    // 5. Formal CCF / FFI Physical Verification Assertions & Traceability (Reasoner)
    // =========================================================================
    assert constraint l3PhysicalDeploymentIndependence {
        doc
        /* Proves L3 monitoring task runs on a physically separate computing node from
         * L1 control and L2 monitoring tasks (mitigates ccfSharedEcu & satisfies
         * indepL3FromL1L2 hardware independence).
         */
        l3QnaTask.scheduler.hostNode != l1ControlTask.scheduler.hostNode and
        l3QnaTask.scheduler.hostNode != l2MonitorTask.scheduler.hostNode
    }

    assert constraint l1L2SharedMpuProtection {
        doc
        /* Because L1 and L2 tasks share FunctionControllerMcu, hardware MPU spatial
         * partitioning must be enabled to support indepL2FromL1 FFI.
         */
        l1ControlTask.scheduler.hostNode == l2MonitorTask.scheduler.hostNode implies
        technicalEgasPlatform.mcu.hasMpuProtection
    }

    assert constraint independentHardwareShutOffEnforced {
        doc
        /* PowerOutputStageHw enforces independent L2 ICO and L3 hardwired shut-off
         * paths unconditionally.
         */
        technicalEgasPlatform.powerStage.hasIndependentHardwareShutOff
    }

    #refinement dependency hwDomainSeparationMitigatesCcfAndL3Ffi
        from l3HardwareDomainIndependence, l3PhysicalDeploymentIndependence
        to ccfSharedEcu, indepL3FromL1L2;

    #refinement dependency mpuPartitioningSupportsL2Ffi
        from l1L2SharedMpuProtection
        to indepL2FromL1;

    // =========================================================================
    // First-Class Fault Mitigation Traceability (PSM-01 ~ PSM-05 -> FLT-01 ~ FLT-06)
    // Enables Reasoner detection of any uncovered SafetyFault.
    // =========================================================================
    #MitigatesFault dependency psm01MitigatesPvsFault
        from psm01_PedalPlausibilityLimpHome
        to faultPvsDeviation;
    #MitigatesFault dependency psm02MitigatesTorqueExcess
        from psm02_TorqueMonitoringSafeState
        to faultTorqueExcess;
    #MitigatesFault dependency psm03MitigatesThrottleFaults
        from psm03_ThrottleActuatorIcoEscalation
        to faultTpsPlausibility, faultThrottleActuatorStuck;
    #MitigatesFault dependency psm04MitigatesExternalCanFault
        from psm04_ExternalAndInputProtection
        to faultExternalCan;
    #MitigatesFault dependency psm05MitigatesControllerFault
        from psm05_L3ControllerMonitoringShutOff
        to faultControllerIntegrity;
} // package EgasArch_Tv_Deployment
