package EgasArch_Tv_Deployment {
    doc
    /* SPES 2020 Technical Viewpoint - Viewpoint Mapping & Physical SM Deployment
     * (Section 7.3 Mapping between Viewpoints).
     * Allocates LV logical components and channels onto TV execution tasks, physical
     * hardware nodes, and communication resources; maps each LogicalSafetyMechanism
     * strictly to the active physical Detection -> Reaction -> SafeState elements
     * (excluding generic host nodes and fault targets); and closes the Reasoner
     * verification chain for CCF/FFI independence.
     */
    private import Allocations::*;
    private import ModelingMetadata::*;
    private import Parts::Part;
    private import Ports::Port;
    private import FunctionalSafetySemanticLibrary::*;
    private import EgasSemanticLibrary::*;
    private import EgasArch_Common_Enums::FaultModeKind;
    private import EgasArch_Common_Metadata::EgasItemSafetyMechanism;
    private import EgasArch_Common_Faults::*;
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
    // 4. Physical-Level Safety Mechanism Deployment (ISO 26262: PSM-01 ~ PSM-05)
    // Reused 5 times across PSM-01 ~ PSM-05; includes ONLY active Detection /
    // Reaction / Safe-State elements per SM chain.
    // =========================================================================
    occurrence def PhysicalSafetyMechanismDeployment {
        ref logicalSm : LogicalSafetyMechanism [1];
        ref action detectionTasks : ExecutionTask [1..*];
        ref action reactionTasks : ExecutionTask [0..*];
        ref part safetyHwMechanisms : Part [0..*];
        ref safetyPorts : Port [0..*];
        ref safetyChannels : PhysicalCommunicationChannel [1..*];
    }

    occurrence <'PSM-01'> psm01_PedalPlausibilityLimpHome : PhysicalSafetyMechanismDeployment {
        doc
        /* SM-01: PVS plausibility detection & limp-home reaction executed by
         * l1InputDiagnostics / l1Control inside l1ControlTask over pvsAnalogBus.
         * Host MCU and fault-originating pedalHw are excluded.
         */
        ref :>> logicalSm = lsm01_PedalPlausibilityLimpHome;
        ref action :>> detectionTasks = l1ControlTask;
        ref action :>> reactionTasks = l1ControlTask;
        ref :>> safetyChannels = technicalEgasPlatform.pvsAnalogBus;

        @EgasItemSafetyMechanism {
            smId = "PSM-01";
            kind = MechanismKind::plausibility;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::deploymentChain;
            abstractionLevel = SmAbstractionLevel::deployment;
            targetFaultModes = "pvsChannelDeviation";
            monitoringLevel = MonitoringLevel::L1;
            egasCategory = EgasMechanismCategory::redundantSensorPlausibility;
            targetFaults = FaultModeKind::pvsChannelDeviation;
        }

        #refinement dependency PSM01RefinesLSM01
            from psm01_PedalPlausibilityLimpHome
            to lsm01_PedalPlausibilityLimpHome;
    }

    occurrence <'PSM-02'> psm02_TorqueMonitoringSafeState : PhysicalSafetyMechanismDeployment {
        doc
        /* SM-02: L2 torque excess detection (l2MonitorTask) and safe-state reaction
         * (l2ReactionOutputTask -> powerStage). Host MCU is excluded.
         */
        ref :>> logicalSm = lsm02_TorqueMonitoringSafeState;
        ref action :>> detectionTasks = l2MonitorTask;
        ref action :>> reactionTasks = l2ReactionOutputTask;
        ref part :>> safetyHwMechanisms = technicalEgasPlatform.powerStage;
        ref :>> safetyChannels = (
            technicalEgasPlatform.pvsAnalogBus, technicalEgasPlatform.engineSensorBus,
            technicalEgasPlatform.mcuToPowerStageCtrl,
        );

        @EgasItemSafetyMechanism {
            smId = "PSM-02";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::deploymentChain;
            abstractionLevel = SmAbstractionLevel::deployment;
            targetFaultModes = "torqueExcess";
            monitoringLevel = MonitoringLevel::L2;
            egasCategory = EgasMechanismCategory::continuousFunctionalMonitoring;
            targetFaults = FaultModeKind::torqueExcess;
        }

        #refinement dependency PSM02RefinesLSM02
            from psm02_TorqueMonitoringSafeState
            to lsm02_TorqueMonitoringSafeState;
    }

    occurrence <'PSM-03'> psm03_ThrottleActuatorIcoEscalation : PhysicalSafetyMechanismDeployment {
        doc
        /* SM-03: TPS/actuator fault detection (l2MonitorTask via tpsAnalogBus) and
         * irreversible ICO reaction (l2ReactionOutputTask -> l2IcoOut -> l2IcoLine ->
         * powerStage). Host MCU and fault-originating throttleHw are excluded.
         */
        ref :>> logicalSm = lsm03_ThrottleActuatorIcoEscalation;
        ref action :>> detectionTasks = l2MonitorTask;
        ref action :>> reactionTasks = l2ReactionOutputTask;
        ref part :>> safetyHwMechanisms = technicalEgasPlatform.powerStage;
        ref :>> safetyPorts = technicalEgasPlatform.mcu.l2IcoOut;
        ref :>> safetyChannels = (
            technicalEgasPlatform.tpsAnalogBus, technicalEgasPlatform.l2IcoLine,
        );

        @EgasItemSafetyMechanism {
            smId = "PSM-03";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::deploymentChain;
            abstractionLevel = SmAbstractionLevel::deployment;
            targetFaultModes = ("tpsPlausibilityDrift", "throttleActuatorStuck",);
            monitoringLevel = MonitoringLevel::L2;
            egasCategory = EgasMechanismCategory::actuatorPlausibility;
            targetFaults = (
                FaultModeKind::tpsPlausibilityDrift, FaultModeKind::throttleActuatorStuck,
            );
        }

        #refinement dependency PSM03RefinesLSM03
            from psm03_ThrottleActuatorIcoEscalation
            to lsm03_ThrottleActuatorIcoEscalation;
    }

    occurrence <'PSM-04'> psm04_ExternalAndInputProtection : PhysicalSafetyMechanismDeployment {
        doc
        /* SM-04: External CAN torque-request CRC/alive/timeout check (vehicleCanBus +
         * l2MonitorTask) and inhibition/safe-state reaction (l2ReactionOutputTask ->
         * powerStage). Host MCU is excluded.
         */
        ref :>> logicalSm = lsm04_ExternalAndInputProtection;
        ref action :>> detectionTasks = l2MonitorTask;
        ref action :>> reactionTasks = l2ReactionOutputTask;
        ref part :>> safetyHwMechanisms = technicalEgasPlatform.powerStage;
        ref :>> safetyChannels = technicalEgasPlatform.vehicleCanBus;

        @EgasItemSafetyMechanism {
            smId = "PSM-04";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::deploymentChain;
            abstractionLevel = SmAbstractionLevel::deployment;
            targetFaultModes = "externalCanFault";
            monitoringLevel = MonitoringLevel::L2;
            egasCategory = EgasMechanismCategory::externalRequestProtection;
            targetFaults = FaultModeKind::externalCanFault;
        }

        #refinement dependency PSM04RefinesLSM04
            from psm04_ExternalAndInputProtection
            to lsm04_ExternalAndInputProtection;
    }

    occurrence <'PSM-05'> psm05_L3ControllerMonitoringShutOff : PhysicalSafetyMechanismDeployment {
        doc
        /* SM-05: Independent L3 Q&A monitoring (l3Asic + l3QnaTask via spiQnaBus) and
         * pure hardware shut-off reaction (hardwiredShutOffOut -> l3ShutOffLine ->
         * powerStage), bypassing the faulty MCU entirely.
         */
        ref :>> logicalSm = lsm05_L3ControllerMonitoringShutOff;
        ref action :>> detectionTasks = l3QnaTask;
        ref part :>> safetyHwMechanisms = (
            technicalEgasPlatform.l3Asic, technicalEgasPlatform.powerStage,
        );
        ref :>> safetyPorts = technicalEgasPlatform.l3Asic.hardwiredShutOffOut;
        ref :>> safetyChannels = (
            technicalEgasPlatform.spiQnaBus, technicalEgasPlatform.l3ShutOffLine,
        );

        @EgasItemSafetyMechanism {
            smId = "PSM-05";
            kind = MechanismKind::watchdog;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::deploymentChain;
            abstractionLevel = SmAbstractionLevel::deployment;
            targetFaultModes = "controllerIntegrityFault";
            monitoringLevel = MonitoringLevel::L3;
            egasCategory = EgasMechanismCategory::qnaControllerMonitoring;
            targetFaults = FaultModeKind::controllerIntegrityFault;
        }

        #refinement dependency PSM05RefinesLSM05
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
        /* Because L1 and L2 tasks share mcu, hardware MPU spatial partitioning must
         * be enabled to support indepL2FromL1 FFI.
         */
        l1ControlTask.scheduler.hostNode == l2MonitorTask.scheduler.hostNode implies
        technicalEgasPlatform.mcu.hasMpuProtection
    }

    assert constraint independentHardwareShutOffEnforced {
        doc
        /* powerStage enforces independent L2 ICO and L3 hardwired shut-off paths
         * unconditionally.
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
