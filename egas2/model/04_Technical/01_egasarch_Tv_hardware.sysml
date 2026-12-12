package EgasArch_Tv_Hardware {
    doc
    /* What: SPES 2020 Technical Viewpoint — Physical Hardware Topology & Communication Resources
     *       (Sections 7.2.1, 7.2.3–7.2.5), defining strongly-typed power/clock domains, reusable
     *       physical ports and communication channels (`BUS-ADC`, `BUS-SO`, `BUS-DRV`), and the
     *       integrated `technicalEgasPlatform` (`TV-PLAT`) with 5 hardware nodes (`HW-PED`,
     *       `HW-MCU`, `HW-L3`, `HW-PWR`, `HW-THR`) and 10 typed physical connections.
     * Why: Realizes the hardware platform needed to prove physical independence (power/clock
     *      separation of L3 ASIC, MPU partitioning on MCU, hardwired shut-off paths to the
     *      actuator power stage) and quantify physical transport and switching delays.
     * Traceability:
     *   - Upstream: Uses `ComputingResource` from `SPES2020SemanticLibrary::TechnicalViewpoint`,
     *               ISO 26262 types from `FunctionalSafetySemanticLibrary`, and `@EgasItemSafetyMechanism`
     *               from `EgasArch_Common_Metadata`.
     *   - Downstream: Referenced by `EgasArch_Tv_Tasks` (scheduler host nodes), `EgasArch_Tv_Deployment`
     *                 (LC/task/channel deployment and `PSM-01`..`05`), `EgasArch_Tv_Scenarios`
     *                 (FDTI/FRTI delay equations), and `EgasArch_Ver_Verification` (`VER-ARCH-01`, `VER-ARCH-02`).
     * Tooling: Attaches `@EgasItemSafetyMechanism` exclusively to active safety detection/reaction
     *          hardware elements (`SM-HW-01..02`, `SM-PT-01..02`, `SM-CH-01..04`), excluding
     *          generic host nodes (`mcu`) and fault targets (`pedalHw`, `throttleHw`), enabling
     *          automated CCF/FFI reasoning and Simulink Transport Delay extraction.
     * Limitations: Abstracts PCB-level schematics, pinouts, EMC protection, and hardware FIT/SPFM/LFM
     *              failure-rate metrics; models single-channel timing delays as worst-case constants.
     */
    private import ScalarValues::*;
    private import SI::*;
    private import FunctionalSafetySemanticLibrary::Types::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SPES2020SemanticLibrary::TechnicalViewpoint::ComputingResource;
    private import EgasSemanticLibrary::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Enums::FaultModeKind;
    private import EgasArch_Common_Metadata::EgasItemSafetyMechanism;

    // =========================================================================
    // 1. Strongly-Typed Hardware Domain Enums & Reusable Base Resources
    // =========================================================================
    enum def PowerDomainKind {
        doc
        /* What: Enumeration of electrically isolated ECU power-supply domains (`vddMcu`,
         *       `vddL3Independent`, `vddPowerStage`).
         * Role: Enables strongly-typed equality checks in `VER-ARCH-02` proving L3 ASIC power independence.
         * Limitations: Models nominal rail separation only; voltage tolerances and OV/UV limits are omitted.
         */
        enum vddMcu;
        enum vddL3Independent;
        enum vddPowerStage;
    }

    enum def ClockDomainKind {
        doc
        /* What: Enumeration of independent hardware clock domains (`clkMcu`, `clkL3Independent`).
         * Role: Enables formal CCF/FFI checks in `VER-ARCH-02` verifying independent L3 oscillator clocking.
         * Limitations: Does not model clock frequency, jitter, or PLL drift bounds.
         */
        enum clkMcu;
        enum clkL3Independent;
    }

    // Reused across `mcu`, `l3Asic`, and `Scheduler.hostNode` (in EgasArch_Tv_Tasks)
    part def EgasComputingResource :> ComputingResource {
        doc
        /* What: Physical computing node specializing SPES 2020 `ComputingResource` with
         *       typed `powerDomain`, `clockDomain`, and `asilCapability`.
         * Role: Base type for `HW-MCU` (`mcu`), `HW-L3` (`l3Asic`), and `Scheduler.hostNode`.
         * Limitations: Abstracts CPU core count, RAM/Flash sizes, and peripheral register maps.
         */
        attribute powerDomain : PowerDomainKind;
        attribute clockDomain : ClockDomainKind;
        attribute asilCapability : AsilLevel;
    }

    // Physical Hardware Interface Ports (Reused 4+ times across hardware nodes)
    port def PhysicalBusPort {
        doc
        /* What: Bidirectional serial bus port (`txFrame`, `rxFrame`) for CAN and SPI links.
         * Contract: Reused across `vehicleCanIn`, `mcu.canInterface`, `mcu.spiQnaPort`, and `l3Asic.spiQnaPort`.
         * Limitations: Untyped frame payloads; bus bit-rate and arbitration are abstracted.
         */
        out item txFrame;
        in item rxFrame;
    }
    port def AnalogLinePort {
        doc
        /* What: Unidirectional analog voltage/signal port (`analogSignal : Real`).
         * Contract: Connects pedal, throttle, and engine sensors to conjugated `~AnalogLinePort` ADC inputs.
         * Limitations: Abstracts voltage scaling, pull-up diagnostics, and ADC bit resolution.
         */
        out attribute analogSignal : Real;
    }
    port def PowerDrivePort {
        doc
        /* What: Unidirectional electrical power/PWM drive port (`driveSignal : Real`).
         * Contract: Connects MCU control outputs and `powerStage` drivers to throttle motor and injectors.
         * Limitations: Abstracts current rating, PWM carrier frequency, and H-bridge protection.
         */
        out attribute driveSignal : Real;
    }
    port def DiscreteShutOffPort {
        doc
        /* What: Unidirectional discrete digital shut-off port (`shutOffActive : Boolean`).
         * Contract: Drives hardwired L2 ICO (`mcu.l2IcoOut`) and L3 shut-off (`l3Asic.hardwiredShutOffOut`)
         *           into `powerStage` hardware AND-gate inputs.
         * Limitations: Abstracts active-low/active-high electrical polarity and pull-down fail-safe resistors.
         */
        out attribute shutOffActive : Boolean;
    }

    // =========================================================================
    // 2. Reusable Physical Communication Channel Definitions (Reused 2+ times)
    // =========================================================================
    abstract connection def PhysicalCommunicationChannel {
        doc
        /* What: Abstract physical bus or hardwired channel carrying frames or analog/discrete
         *       signals with `transportDelay` and `hasEndToEndProtection`.
         * Role: Base connection type mapped to Simulink Transport Delay blocks and analytical
         *       FDTI/FRTI timing equations in `04_egasArch_Tv_Scenarios` and `VER-ARCH-01`.
         * Limitations: Uses worst-case constant `transportDelay` without jitter or bus-load queueing.
         */
        attribute transportDelay : DurationQuantity;
        attribute hasEndToEndProtection : Boolean;
    }

    connection def <'BUS-ADC'> AnalogSensorChannel :> PhysicalCommunicationChannel {
        doc
        /* What: Dual-channel analog wiring and ADC conversion channel (`transportDelay = 1 ms`,
         *       no E2E protection) for `PVS1`/`PVS2`, `TPS1`/`TPS2`, and engine sensors.
         * Role: Active physical detection channel (`SM-CH-03`) in `PSM-01`, `PSM-02`, and `PSM-03`.
         * Limitations: Abstracts ADC sampling jitter, filtering lag, and harness short-circuit modes.
         */
        :>> transportDelay = 1 [milli * s];
        :>> hasEndToEndProtection = false;
        end sensorEnd;
        end mcuEnd : ~AnalogLinePort;

        @EgasItemSafetyMechanism {
            smId = "SM-CH-03";
            kind = MechanismKind::plausibility;
            scope = SmScopeKind::detection;
            elementKind = SmElementKind::physicalChannel;
            abstractionLevel = SmAbstractionLevel::physical;
            targetFaultModes = ("pvsChannelDeviation", "tpsPlausibilityDrift");
            monitoringLevel = MonitoringLevel::L1;
            egasCategory = EgasMechanismCategory::redundantSensorPlausibility;
            targetFaults = (
                FaultModeKind::pvsChannelDeviation, FaultModeKind::tpsPlausibilityDrift
            );
        }
    }

    connection def <'BUS-SO'> HardwiredShutOffLine :> PhysicalCommunicationChannel {
        doc
        /* What: Dedicated discrete hardware shut-off line (`transportDelay = 1 ms`) routing
         *       L2 ICO or L3 independent shut-off directly to `powerStage`.
         * Role: Active physical reaction channel (`SM-CH-04`) in `PSM-03` and `PSM-05`, bypassing
         *       main MCU software for Stage 3 `FullCutOff`.
         * Limitations: Does not model wire-break or stuck-at-high latent fault detection on the line.
         */
        :>> transportDelay = 1 [milli * s];
        :>> hasEndToEndProtection = false;
        end sourceEnd : DiscreteShutOffPort;
        end targetEnd : ~DiscreteShutOffPort;

        @EgasItemSafetyMechanism {
            smId = "SM-CH-04";
            kind = MechanismKind::hardwareShutOff;
            scope = SmScopeKind::reaction;
            elementKind = SmElementKind::physicalChannel;
            abstractionLevel = SmAbstractionLevel::physical;
            targetFaultModes = ("throttleActuatorStuck", "controllerIntegrityFault");
            monitoringLevel = MonitoringLevel::L3;
            egasCategory = EgasMechanismCategory::independentShutoffPath;
            targetFaults = (
                FaultModeKind::throttleActuatorStuck, FaultModeKind::controllerIntegrityFault
            );
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e111", "EGAS-e127"); }
    }

    connection def <'BUS-DRV'> PowerDriveChannel :> PhysicalCommunicationChannel {
        doc
        /* What: Electrical power/PWM drive channel (`transportDelay = 1 ms`) linking `mcu`,
         *       `powerStage`, `throttleHw`, and external fuel injectors.
         * Role: Carries nominal propulsion drive signals and power-stage outputs.
         * Limitations: Abstracts inductive load transients and driver over-current shutdown.
         */
        :>> transportDelay = 1 [milli * s];
        :>> hasEndToEndProtection = false;
        end driverEnd : PowerDrivePort;
        end loadEnd;
    }

    // =========================================================================
    // 3. Integrated Technical Hardware Platform Topology
    // Single-use hardware node `part def`s (5) and single-use bus `connection def`s (2)
    // are inlined directly as usages inside `technicalEgasPlatform`.
    // =========================================================================
    part <'TV-PLAT'> technicalEgasPlatform {
        doc
        /* What: Integrated physical hardware platform (`TV-PLAT`) connecting 5 hardware nodes
         *       (`HW-PED`, `HW-MCU`, `HW-L3`, `HW-PWR`, `HW-THR`) via 10 typed
         *       `PhysicalCommunicationChannel` connections.
         * Why: Serves as the single physical subject for deployment (`03_egasArch_Tv_Deployment`),
         *      fault-injection timing (`04_egasArch_Tv_Scenarios`), and formal architecture
         *      verification (`VER-ARCH-01`, `VER-ARCH-02`).
         * Links: Satisfies `indepL3FromL1L2` in `EgasArch_Tv_Deployment`; exposed in `VW-05`
         *        and `VW-08`.
         * Limitations: Excludes non-EGAS vehicle ECUs, battery distribution, and mechanical engine plant.
         */
        port vehicleCanIn : PhysicalBusPort;
        port engineSensorIn : ~AnalogLinePort;
        port fuelInjectorOut : PowerDrivePort;

        part <'HW-PED'> pedalHw {
            doc
            /* What: Dual-channel accelerator pedal sensor hardware (`HW-PED`, ASIL B, 2 channels)
             *       providing electrically separated `PVS1`/`PVS2` analog signals.
             * Why: Physically realizes `LC-PED` (`accelerationPedal`) to prevent single-point
             *      pedal sensor failures (`SYSR-16`, `EGAS-e75`, `EGAS-e95`).
             * Links: Allocated from `logicalEgasWb.accelerationPedal`; connected to `mcu.pvsAnalogIn`
             *        via `pvsAnalogBus`.
             * Limitations: Fault-originating target excluded from `@EgasItemSafetyMechanism` tagging.
             */
            attribute asilCapability : AsilLevel = AsilLevel::B;
            attribute channelCount : Integer = 2;

            port pvsAnalogOut : AnalogLinePort;

            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e75", "EGAS-e95", "EGAS-e168"); }
        }

        part <'HW-MCU'> mcu : EgasComputingResource {
            doc
            /* What: Main ECU microcontroller (`HW-MCU`, ASIL B, `vddMcu`, `clkMcu`) hosting
             *       Level 1 and Level 2 software tasks with hardware MPU partitioning
             *       (`hasMpuProtection = true`) and dual ADC channels (`hasDualAdcChannels = true`).
             * Why: Provides spatial isolation between L1 and L2 tasks (`indepL2FromL1`) and hosts
             *      the dedicated `l2IcoOut` discrete shut-off pin (`SM-PT-01`) for Stage 2 ICO.
             * Links: Hosts `mcuScheduler` and `l1ControlTask`, `l2MonitorTask`, `l2ReactionOutputTask`;
             *        satisfies `indepL2FromL1`; supervised by `l3Asic` over `spiQnaBus`.
             * Tooling: Generic host node is intentionally untagged as a safety mechanism; only
             *          `l2IcoOut` carries `@EgasItemSafetyMechanism` (`SM-PT-01`).
             * Limitations: Single-MCU execution host remains vulnerable to `ccfSharedEcu` (mitigated by `HW-L3`).
             */
            :>> powerDomain = PowerDomainKind::vddMcu;
            :>> clockDomain = ClockDomainKind::clkMcu;
            :>> asilCapability = AsilLevel::B;
            attribute hasMpuProtection : Boolean = true;
            attribute hasDualAdcChannels : Boolean = true;

            port pvsAnalogIn : ~AnalogLinePort;
            port tpsAnalogIn : ~AnalogLinePort;
            port engineSensorIn : ~AnalogLinePort;
            port canInterface : PhysicalBusPort;
            port spiQnaPort : PhysicalBusPort;
            port powerStageCtrlOut : PowerDrivePort;
            port l2IcoOut : DiscreteShutOffPort {
                @EgasItemSafetyMechanism {
                    smId = "SM-PT-01";
                    kind = MechanismKind::hardwareShutOff;
                    scope = SmScopeKind::reaction;
                    elementKind = SmElementKind::physicalPort;
                    abstractionLevel = SmAbstractionLevel::physical;
                    targetFaultModes = "throttleActuatorStuck";
                    monitoringLevel = MonitoringLevel::L2;
                    egasCategory = EgasMechanismCategory::independentShutoffPath;
                    targetFaults = FaultModeKind::throttleActuatorStuck;
                }
            }

            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e76", "EGAS-e101", "EGAS-e127"); }
        }

        part <'HW-L3'> l3Asic : EgasComputingResource {
            doc
            /* What: Physically independent Level 3 monitoring ASIC (`HW-L3` / `L3_MM`, ASIL B)
             *       operating on isolated power (`vddL3Independent`) and clock (`clkL3Independent`)
             *       domains with a hardwired shut-off output (`hardwiredShutOffOut`, `SM-PT-02`).
             * Why: Mitigates `ccfSharedEcu` by supervising `HW-MCU` via cyclic SPI Q&A and power/reset
             *      monitoring, capable of forcing `FullCutOff` even if the main MCU hangs (`EGAS SReq-07`).
             * Links: Hosts `l3AsicScheduler` and `l3QnaTask` (`LC-06`); primary hardware mechanism
             *        (`SM-HW-01`) in `PSM-05`; formally verified for power/clock/node independence in `VER-ARCH-02`.
             * Limitations: Abstracts internal watchdog silicon architecture and reset-pin pulse timing.
             */
            :>> powerDomain = PowerDomainKind::vddL3Independent;
            :>> clockDomain = ClockDomainKind::clkL3Independent;
            :>> asilCapability = AsilLevel::B;
            attribute monitorsMcuPowerAndReset : Boolean = true;

            port spiQnaPort : ~PhysicalBusPort;
            port hardwiredShutOffOut : DiscreteShutOffPort {
                @EgasItemSafetyMechanism {
                    smId = "SM-PT-02";
                    kind = MechanismKind::hardwareShutOff;
                    scope = SmScopeKind::reaction;
                    elementKind = SmElementKind::physicalPort;
                    abstractionLevel = SmAbstractionLevel::physical;
                    targetFaultModes = "controllerIntegrityFault";
                    monitoringLevel = MonitoringLevel::L3;
                    egasCategory = EgasMechanismCategory::independentShutoffPath;
                    targetFaults = FaultModeKind::controllerIntegrityFault;
                }
            }

            @EgasItemSafetyMechanism {
                smId = "SM-HW-01";
                kind = MechanismKind::watchdog;
                scope = SmScopeKind::endToEnd;
                elementKind = SmElementKind::hwElement;
                abstractionLevel = SmAbstractionLevel::physical;
                targetFaultModes = "controllerIntegrityFault";
                monitoringLevel = MonitoringLevel::L3;
                egasCategory = EgasMechanismCategory::qnaControllerMonitoring;
                targetFaults = FaultModeKind::controllerIntegrityFault;
            }
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e111", "EGAS-e339", "EGAS-e343"); }
        }

        part <'HW-PWR'> powerStage {
            doc
            /* What: Actuator power output stage (`HW-PWR`, ASIL B, `vddPowerStage`,
             *       `shutOffSwitchingTime = 5 ms`) combining throttle H-bridge driver and fuel
             *       injector cut-off switches behind a hardware AND-gate.
             * Why: Guarantees unconditional de-energization of throttle and fuel injectors whenever
             *      either `l2IcoIn` or `l3ShutOffIn` is asserted, independently of MCU PWM control.
             * Links: Allocated from `logicalEgasWb.ecu.l2Output`; active hardware reaction mechanism
             *        (`SM-HW-02`) in `PSM-02`..`PSM-05`; verified in `VER-ARCH-01` and `VER-ARCH-02`.
             * Limitations: Abstracts MOSFET/H-bridge thermal protection and dual-path latent fault testing.
             */
            attribute powerDomain : PowerDomainKind = PowerDomainKind::vddPowerStage;
            attribute asilCapability : AsilLevel = AsilLevel::B;
            attribute hasIndependentHardwareShutOff : Boolean = true;
            attribute shutOffSwitchingTime : DurationQuantity = 5 [milli * s];

            port mcuCtrlIn : ~PowerDrivePort;
            port l2IcoIn : ~DiscreteShutOffPort;
            port l3ShutOffIn : ~DiscreteShutOffPort;
            port throttleDriveOut : PowerDrivePort;
            port fuelInjectorOut : PowerDrivePort;

            @EgasItemSafetyMechanism {
                smId = "SM-HW-02";
                kind = MechanismKind::hardwareShutOff;
                scope = SmScopeKind::reaction;
                elementKind = SmElementKind::hwElement;
                abstractionLevel = SmAbstractionLevel::physical;
                targetFaultModes = (
                    "torqueExcess", "throttleActuatorStuck", "externalCanFault",
                    "controllerIntegrityFault"
                );
                monitoringLevel = MonitoringLevel::L2;
                egasCategory = EgasMechanismCategory::independentShutoffPath;
                targetFaults = (
                    FaultModeKind::torqueExcess, FaultModeKind::throttleActuatorStuck,
                    FaultModeKind::externalCanFault, FaultModeKind::controllerIntegrityFault
                );
            }
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e127", "EGAS-e403", "EGAS-e489"); }
        }

        part <'HW-THR'> throttleHw {
            doc
            /* What: Electronic throttle body hardware (`HW-THR`, ASIL B) integrating a DC motor
             *       actuator with fail-safe mechanical return spring (`defaultMechanicalSpringReturn = true`)
             *       and dual `TPS1`/`TPS2` position sensors.
             * Why: Physically realizes `LC-THR` (`throttleValve`), ensuring safe limp-home closure
             *      when de-energized by `powerStage` and redundant feedback for Level 2 monitoring.
             * Links: Allocated from `logicalEgasWb.throttleValve`; connected via `powerStageToThrottle`
             *        and `tpsAnalogBus`.
             * Limitations: Fault-originating target excluded from `@EgasItemSafetyMechanism` tagging.
             */
            attribute asilCapability : AsilLevel = AsilLevel::B;
            attribute channelCount : Integer = 2;
            attribute defaultMechanicalSpringReturn : Boolean = true;

            port throttleDriveIn : ~PowerDrivePort;
            port tpsAnalogOut : AnalogLinePort;

            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e77", "EGAS-e96", "EGAS-e154"); }
        }

        // Typed Physical Communication Connections (referenced by 03_EgasArch_Tv_Deployment)
        connection pvsAnalogBus : AnalogSensorChannel
            connect pedalHw.pvsAnalogOut to mcu.pvsAnalogIn;
        connection tpsAnalogBus : AnalogSensorChannel
            connect throttleHw.tpsAnalogOut to mcu.tpsAnalogIn;
        connection engineSensorBus : AnalogSensorChannel
            connect engineSensorIn to mcu.engineSensorIn;

        connection <'BUS-CAN'> vehicleCanBus : PhysicalCommunicationChannel
            connect vehicleCanIn to mcu.canInterface {
            doc
            /* What: E2E-protected vehicle CAN bus (`transportDelay = 2 ms`, `frameCycleTime = 10 ms`)
             *       carrying external ECU `TorqueInterventionRequest` frames with CRC and alive counter.
             * Role: Active physical detection channel (`SM-CH-01`) in `PSM-04` and `SCN-SM04`.
             * Limitations: Abstracts CAN bit-rate, arbitration priority, and bus-off recovery behavior.
             */
            :>> transportDelay = 2 [milli * s];
            :>> hasEndToEndProtection = true;
            attribute frameCycleTime : DurationQuantity = 10 [milli * s];

            @EgasItemSafetyMechanism {
                smId = "SM-CH-01";
                kind = MechanismKind::monitor;
                scope = SmScopeKind::detection;
                elementKind = SmElementKind::physicalChannel;
                abstractionLevel = SmAbstractionLevel::physical;
                targetFaultModes = "externalCanFault";
                monitoringLevel = MonitoringLevel::L2;
                egasCategory = EgasMechanismCategory::externalRequestProtection;
                targetFaults = FaultModeKind::externalCanFault;
            }
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e51", "EGAS-e108", "EGAS-e494"); }
        }

        connection <'BUS-SPI'> spiQnaBus : PhysicalCommunicationChannel
            connect mcu.spiQnaPort to l3Asic.spiQnaPort {
            doc
            /* What: Dedicated SPI link (`transportDelay = 1 ms`) connecting `mcu` (`L3_SW`) and
             *       `l3Asic` (`L3_MM`) for cyclic `QnaQuestion` / `QnaAnswer` exchanges.
             * Role: Active physical detection channel (`SM-CH-02`) in `PSM-05` and `SCN-SM05`.
             * Limitations: Abstracts SPI clock frequency, chip-select framing, and DMA buffering.
             */
            :>> transportDelay = 1 [milli * s];
            :>> hasEndToEndProtection = false;

            @EgasItemSafetyMechanism {
                smId = "SM-CH-02";
                kind = MechanismKind::watchdog;
                scope = SmScopeKind::detection;
                elementKind = SmElementKind::physicalChannel;
                abstractionLevel = SmAbstractionLevel::physical;
                targetFaultModes = "controllerIntegrityFault";
                monitoringLevel = MonitoringLevel::L3;
                egasCategory = EgasMechanismCategory::qnaControllerMonitoring;
                targetFaults = FaultModeKind::controllerIntegrityFault;
            }
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e340", "EGAS-e369"); }
        }

        connection mcuToPowerStageCtrl : PowerDriveChannel
            connect mcu.powerStageCtrlOut to powerStage.mcuCtrlIn;
        connection l2IcoLine : HardwiredShutOffLine connect mcu.l2IcoOut to powerStage.l2IcoIn;
        connection l3ShutOffLine : HardwiredShutOffLine
            connect l3Asic.hardwiredShutOffOut to powerStage.l3ShutOffIn;
        connection powerStageToThrottle : PowerDriveChannel
            connect powerStage.throttleDriveOut to throttleHw.throttleDriveIn;
        connection fuelInjectorDrive : PowerDriveChannel
            connect powerStage.fuelInjectorOut to fuelInjectorOut;
    }
} // package EgasArch_Tv_Hardware
