package EgasArch_Tv_Deployment {
    doc
    /* What: SPES 2020 Technical Viewpoint — Viewpoint Mapping & Physical Safety Mechanism
     *       Deployment (Section 7.3), allocating logical components and channels onto execution
     *       tasks, hardware nodes, and physical buses, deploying `PSM-01` through `PSM-05`,
     *       closing `indepL2FromL1` / `indepL3FromL1L2` FFI satisfactions, and linking
     *       `PSM-01`..`05` to `FLT-01`..`06` via `#MitigatesFault`.
     * Why: Bridges the hardware-independent Logical Viewpoint (`03_Logical`) to the concrete
     *      Technical Platform (`04_Physical`), isolating exclusively active Detection -> Reaction
     *      -> SafeState physical elements per safety mechanism chain for ISO 26262 auditability.
     * Traceability:
     *   - Upstream: Allocates `LC-01`..`LC-06`, `LC-PED`, `LC-THR`, `l2MonitorSud`, and 5 logical
     *               channels from `EgasArch_Lwb_Logical` / `EgasArch_Lwb_L2Monitor` onto
     *               `EgasArch_Tv_Tasks` and `EgasArch_Tv_Hardware`; refines `LSM-01`..`05` and
     *               `ccfSharedEcu`; satisfies `indepL2FromL1` and `indepL3FromL1L2`.
     *   - Downstream: Referenced 1:1 by `SCN-SM01`..`05` in `EgasArch_Tv_Scenarios` and
     *                 `VER-SM01`..`05` / `VER-ARCH-02` in `EgasArch_Ver_Verification`; exposed in
     *                 `VW-08`, `VW-09`, and `VW-12`.
     * Tooling: Uses `PhysicalSafetyMechanismDeployment`, `@EgasItemSafetyMechanism`, and
     *          `#MitigatesFault` so SysML v2 reasoners can verify 100% fault coverage and
     *          active-element isolation without generic host-node pollution.
     * Limitations: Formal FFI/CCF independence predicates are evaluated in `VER-ARCH-02` rather
     *              than asserted as axioms here; memory-region and AUTOSAR ECUC mappings are omitted.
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
        doc
        /* What: Reusable physical deployment record binding a `LogicalSafetyMechanism` to
         *       its active physical `detectionTasks`, `reactionTasks`, `safetyHwMechanisms`,
         *       `safetyPorts`, and `safetyChannels`.
         * Role: Instantiated by `PSM-01`..`PSM-05` to enforce strict active-element isolation
         *       (excluding generic host nodes and fault-originating targets).
         * Limitations: Structural deployment inventory only; timing values are computed in `04_Tv_Scenarios`.
         */
        ref logicalSm : LogicalSafetyMechanism [1];
        ref action detectionTasks : ExecutionTask [1..*];
        ref action reactionTasks : ExecutionTask [0..*];
        ref part safetyHwMechanisms : Part [0..*];
        ref safetyPorts : Port [0..*];
        ref safetyChannels : PhysicalCommunicationChannel [1..*];
    }

    occurrence <'PSM-01'> psm01_PedalPlausibilityLimpHome : PhysicalSafetyMechanismDeployment {
        doc
        /* What: Physical deployment of `LSM-01` (`PSM-01`): `PVS1`/`PVS2` plausibility detection
         *       and limp-home torque limitation executed by `l1ControlTask` over `pvsAnalogBus`.
         * Why: Maps Level 1 pedal-fault containment onto concrete physical software and ADC
         *      resources while excluding the generic host `mcu` and fault-originating `pedalHw`.
         * Links: Refines `lsm01_PedalPlausibilityLimpHome`; mitigates `faultPvsDeviation` (`FLT-01`);
         *        exercised by `SCN-SM01` and verified by `VER-SM01`.
         * Tooling: Tagged with `@EgasItemSafetyMechanism` (`MonitoringLevel::L1`, `deploymentChain`).
         * Limitations: Single-task detection and reaction (`l1ControlTask`); relies on `PSM-02`
         *              as independent Level 2 backup if Level 1 software fails.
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
        /* What: Physical deployment of `LSM-02` (`PSM-02`): Level 2 torque-excess detection
         *       (`l2MonitorTask`) and safe-state reaction (`l2ReactionOutputTask` -> `powerStage`)
         *       over `pvsAnalogBus`, `engineSensorBus`, and `mcuToPowerStageCtrl`.
         * Why: Realizes continuous Level 2 functional monitoring and safe-state actuation across
         *      higher-priority MCU tasks and the actuator power stage while excluding generic `mcu`.
         * Links: Refines `lsm02_TorqueMonitoringSafeState`; mitigates `faultTorqueExcess` (`FLT-02`);
         *        exercised by `SCN-SM02` and verified by `VER-SM02`.
         * Tooling: Tagged with `@EgasItemSafetyMechanism` (`MonitoringLevel::L2`, `deploymentChain`).
         * Limitations: Shares `HW-MCU` with Level 1; spatial isolation relies on MPU (`VER-ARCH-02`).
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
        /* What: Physical deployment of `LSM-03` (`PSM-03`): TPS/actuator fault detection
         *       (`l2MonitorTask` via `tpsAnalogBus`) and irreversible ICO reaction
         *       (`l2ReactionOutputTask` -> `mcu.l2IcoOut` -> `l2IcoLine` -> `powerStage`).
         * Why: Establishes a dedicated hardwired Stage 2 ICO path from Level 2 reaction to the
         *      power stage, excluding generic `mcu` and fault-originating `throttleHw`.
         * Links: Refines `lsm03_ThrottleActuatorIcoEscalation`; mitigates `faultTpsPlausibility`
         *        (`FLT-03`) and `faultThrottleActuatorStuck` (`FLT-04`); exercised by `SCN-SM03`
         *        and verified by `VER-SM03`.
         * Tooling: Tagged with `@EgasItemSafetyMechanism` (`MonitoringLevel::L2`, `actuatorPlausibility`).
         * Limitations: Relies on `HW-MCU` liveness for `l2IcoOut` assertion; MCU hang is covered by `PSM-05`.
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
        /* What: Physical deployment of `LSM-04` (`PSM-04`): external CAN torque-request
         *       CRC/alive/timeout validation (`vehicleCanBus` + `l2MonitorTask`) and inhibition/
         *       safe-state reaction (`l2ReactionOutputTask` -> `powerStage`).
         * Why: Maps external ECU bus-fault detection and containment onto concrete CAN and
         *      Level 2 task resources while excluding the generic `mcu` host.
         * Links: Refines `lsm04_ExternalAndInputProtection`; mitigates `faultExternalCan` (`FLT-05`);
         *        exercised by `SCN-SM04` and verified by `VER-SM04`.
         * Tooling: Tagged with `@EgasItemSafetyMechanism` (`MonitoringLevel::L2`, `externalRequestProtection`).
         * Limitations: Abstracts CAN controller hardware mailbox filtering and bus-off diagnostics.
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
        /* What: Physical deployment of `LSM-05` (`PSM-05`): independent Level 3 Q&A monitoring
         *       (`l3Asic` + `l3QnaTask` over `spiQnaBus`) and pure hardware shut-off reaction
         *       (`l3Asic.hardwiredShutOffOut` -> `l3ShutOffLine` -> `powerStage`).
         * Why: Bypasses the main MCU completely on controller integrity failure, delivering
         *      hardware-independent Stage 3 `FullCutOff` (`reactionTasks` intentionally empty).
         * Links: Refines `lsm05_L3ControllerMonitoringShutOff`; mitigates `faultControllerIntegrity`
         *        (`FLT-06`) and `ccfSharedEcu`; exercised by `SCN-SM05` and verified by `VER-SM05`.
         * Tooling: Tagged with `@EgasItemSafetyMechanism` (`MonitoringLevel::L3`, `watchdog`).
         * Limitations: Assumes `powerStage` hardware AND-gate remains intact under MCU failure.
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
    // 5. FFI Requirement Satisfaction & CCF Mitigation Traceability
    //    (Formal independence checks are executed in VER-ARCH-02 rather than asserted as axioms.)
    // =========================================================================
    satisfy indepL2FromL1 by technicalEgasPlatform.mcu;
    satisfy indepL3FromL1L2 by technicalEgasPlatform;

    #refinement dependency l3PhysicalSeparationMitigatesCcf
        from technicalEgasPlatform::l3Asic, l3QnaTask
        to ccfSharedEcu;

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
