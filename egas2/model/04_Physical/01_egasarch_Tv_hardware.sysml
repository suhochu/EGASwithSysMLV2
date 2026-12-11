package EgasArch_Tv_Hardware {
    doc
    /* SPES 2020 Technical Viewpoint - Hardware Topology & Communication Resources
     * (Section 7.2.1, 7.2.3, 7.2.4, 7.2.5).
     * Reuses `ComputingResource` from `SPES2020SemanticLibrary::TechnicalViewpoint`,
     * ISO 26262 types from `FunctionalSafetySemanticLibrary`, EGAS monitoring metadata
     * from `EgasSemanticLibrary` & `EgasArch_Common_Metadata`, and inlines all
     * single-use hardware node and single-use bus definitions directly into
     * `technicalEgasPlatform`.
     *
     * `@EgasItemSafetyMechanism` is attached ONLY to physical elements that actively
     * perform safety detection or reaction (excluding generic host nodes and fault targets).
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
        enum vddMcu;
        enum vddL3Independent;
        enum vddPowerStage;
    }

    enum def ClockDomainKind {
        enum clkMcu;
        enum clkL3Independent;
    }

    // Reused across `mcu`, `l3Asic`, and `Scheduler.hostNode` (in EgasArch_Tv_Tasks)
    part def EgasComputingResource :> ComputingResource {
        doc
        /* Physical execution node specializing SPES 2020 `ComputingResource` with
         * strongly-typed power/clock domains for Reasoner-based CCF/FFI checks.
         */
        attribute powerDomain : PowerDomainKind;
        attribute clockDomain : ClockDomainKind;
        attribute asilCapability : AsilLevel;
    }

    // Physical Hardware Interface Ports (Reused 4+ times across hardware nodes)
    port def PhysicalBusPort {
        out item txFrame;
        in item rxFrame;
    }
    port def AnalogLinePort {
        out attribute analogSignal : Real;
    }
    port def PowerDrivePort {
        out attribute driveSignal : Real;
    }
    port def DiscreteShutOffPort {
        out attribute shutOffActive : Boolean;
    }

    // =========================================================================
    // 2. Reusable Physical Communication Channel Definitions (Reused 2+ times)
    // =========================================================================
    abstract connection def PhysicalCommunicationChannel {
        doc
        /* Abstract physical bus or hardwired channel carrying encapsulated frames or
         * analog/discrete signals (mapped to Simulink Transport Delay).
         */
        attribute transportDelay : DurationQuantity;
        attribute hasEndToEndProtection : Boolean;
    }

    connection def <'BUS-ADC'> AnalogSensorChannel :> PhysicalCommunicationChannel {
        doc
        /* Dual-channel analog wiring + ADC conversion path for PVS1/2, TPS1/2, and
         * engine sensors (SM-01, SM-03).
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
        /* Dedicated discrete hardware shut-off line to powerStage (L2 ICO or L3
         * independent shut-off bypassing mcu; SM-03, SM-05).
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
        /* Electrical power/PWM drive channel between mcu, powerStage, and
         * throttleHw / fuel injectors.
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
        /* Integrated physical hardware topology of the EGAS technical platform,
         * linking 5 hardware nodes directly via 10 typed PhysicalCommunicationChannel
         * connections.
         */
        port vehicleCanIn : PhysicalBusPort;
        port engineSensorIn : ~AnalogLinePort;
        port fuelInjectorOut : PowerDrivePort;

        part <'HW-PED'> pedalHw {
            doc
            /* Dual-channel accelerator pedal sensor hardware (PVS1/PVS2) with electrically
             * separated analog channels (fault target monitored by SM-01, SYSR-16).
             */
            attribute asilCapability : AsilLevel = AsilLevel::B;
            attribute channelCount : Integer = 2;

            port pvsAnalogOut : AnalogLinePort;

            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e75", "EGAS-e95", "EGAS-e168"); }
        }

        part <'HW-MCU'> mcu : EgasComputingResource {
            doc
            /* Main ECU microcontroller hosting L1 control/diagnostics and L2 monitoring/
             * reaction SW tasks. As a generic execution host, the MCU itself is NOT tagged
             * as a Safety Mechanism; only its dedicated L2 ICO discrete output port is.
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
            /* Physically independent Level 3 monitoring module (L3_MM watchdog/Q&A ASIC)
             * with dedicated power/clock domains and a direct hardwired shut-off line to
             * the power output stage, mitigating ccfSharedEcu (EGAS SReq-07, e339, e343).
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
            /* Actuator power output stage (throttle H-Bridge driver + fuel injector cut-off
             * switch). Implements a hardware AND-gate so either L2 ICO or L3 hardwired
             * shut-off unconditionally de-energizes throttle and cuts fuel (SM-02~SM-05).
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
            /* Electronic throttle body hardware: DC motor actuator with mechanical return
             * spring (default limp-home position when de-energized) and dual TPS1/TPS2
             * sensors (fault target monitored by SM-03, SYSR-17).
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
            /* Vehicle CAN bus carrying external ECU TorqueInterventionRequest frames
             * encapsulated with CRC checksum and aliveCounter (SM-04, SYSR-08).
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
            /* Dedicated SPI link between mcu (L3_SW) and l3Asic (L3_MM) carrying
             * QnaQuestion / QnaAnswer frames (SM-05).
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

    // =========================================================================
    // Ontology-Ready Hardware Independence Assertions (Reasoner Verification)
    // =========================================================================
    assert constraint l3HardwareDomainIndependence {
        doc
        /* l3Asic (L3_MM) must have distinct power and clock domains from mcu
         * to mitigate ccfSharedEcu (EGAS-e339, e343).
         */
        technicalEgasPlatform.l3Asic.powerDomain != technicalEgasPlatform.mcu.powerDomain and
        technicalEgasPlatform.l3Asic.clockDomain != technicalEgasPlatform.mcu.clockDomain
    }
} // package EgasArch_Tv_Hardware
