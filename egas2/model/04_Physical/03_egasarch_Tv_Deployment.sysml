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
    private import ScalarValues::String;
    private import Parts::Part;
    private import EgasArch_Lwb_Logical::*;
    private import EgasArch_Lwb_L2Monitor::l2MonitorSud;
    private import EgasArch_Tv_Hardware::*;
    private import EgasArch_Tv_Tasks::*;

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
    // Maps each LV SafetyMechanismChain to all physical HW nodes, physical buses,
    // and execution tasks realizing that chain (FMEDA / System Composer SSOT).
    // =========================================================================
    occurrence def PhysicalSafetyMechanismDeployment {
        attribute smId : String;
        ref logicalSm : SafetyMechanismChain [1];
        ref part hardwareNodes : Part [1..*];
        ref physicalChannels : CommunicationResource [1..*];
        ref action executionTasks : ExecutionTask [1..*];
    }

    occurrence <'PSM-01'> psm01_PedalPlausibilityLimpHome : PhysicalSafetyMechanismDeployment {
        :>> smId = "SM-01";
        ref :>> logicalSm = sm01_PedalPlausibilityLimpHome;
        ref part :>> hardwareNodes = (technicalEgasPlatform.pedalHw, technicalEgasPlatform.mcu);
        ref :>> physicalChannels = technicalEgasPlatform.pvsAnalogBus;
        ref action :>> executionTasks = l1ControlTask;
    }

    occurrence <'PSM-02'> psm02_TorqueMonitoringSafeState : PhysicalSafetyMechanismDeployment {
        :>> smId = "SM-02";
        ref :>> logicalSm = sm02_TorqueMonitoringSafeState;
        ref part :>> hardwareNodes = (technicalEgasPlatform.mcu, technicalEgasPlatform.powerStage);
        ref :>> physicalChannels = (
            technicalEgasPlatform.pvsAnalogBus, technicalEgasPlatform.engineSensorBus,
            technicalEgasPlatform.mcuToPowerStageCtrl
        );
        ref action :>> executionTasks = (l2MonitorTask, l2ReactionOutputTask);
    }

    occurrence <'PSM-03'> psm03_ThrottleActuatorIcoEscalation : PhysicalSafetyMechanismDeployment {
        :>> smId = "SM-03";
        ref :>> logicalSm = sm03_ThrottleActuatorIcoEscalation;
        ref part :>> hardwareNodes = (
            technicalEgasPlatform.throttleHw, technicalEgasPlatform.mcu,
            technicalEgasPlatform.powerStage
        );
        ref :>> physicalChannels = (
            technicalEgasPlatform.tpsAnalogBus, technicalEgasPlatform.l2IcoLine,
            technicalEgasPlatform.powerStageToThrottle, technicalEgasPlatform.fuelInjectorDrive
        );
        ref action :>> executionTasks = (l2MonitorTask, l2ReactionOutputTask);
    }

    occurrence <'PSM-04'> psm04_ExternalAndInputProtection : PhysicalSafetyMechanismDeployment {
        :>> smId = "SM-04";
        ref :>> logicalSm = sm04_ExternalAndInputProtection;
        ref part :>> hardwareNodes = technicalEgasPlatform.mcu;
        ref :>> physicalChannels = technicalEgasPlatform.vehicleCanBus;
        ref action :>> executionTasks = (l1ControlTask, l2MonitorTask, l2ReactionOutputTask);
    }

    occurrence <'PSM-05'> psm05_L3ControllerMonitoringShutOff : PhysicalSafetyMechanismDeployment {
        :>> smId = "SM-05";
        ref :>> logicalSm = sm05_L3ControllerMonitoringShutOff;
        ref part :>> hardwareNodes = (
            technicalEgasPlatform.l3Asic, technicalEgasPlatform.mcu,
            technicalEgasPlatform.powerStage
        );
        ref :>> physicalChannels = (
            technicalEgasPlatform.spiQnaBus, technicalEgasPlatform.l3ShutOffLine,
            technicalEgasPlatform.fuelInjectorDrive
        );
        ref action :>> executionTasks = (l3QnaTask, l1ControlTask);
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
} // package EgasArch_Tv_Deployment
