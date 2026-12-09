package EgasArch_Tv_Hardware {
    doc
    /* SPES 2020 Technical Viewpoint - Hardware Topology & Communication Resources
     * (Section 7.2.1, 7.2.3, 7.2.4, 7.2.5).
     * Uses strongly-typed domain enums (PowerDomainKind, ClockDomainKind) on
     * ComputingResource and typed `connection def` connectors for physical
     * CommunicationResources, keeping the model concise, Reasoner-ready, and
     * directly mappable to System Composer / Simulink connectors.
     *
     * @SafetyMechanism is attached ONLY to physical elements that actively perform
     * safety detection or reaction (excluding generic host nodes and fault targets).
     */
    private import ScalarValues::*;
    private import SI::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Enums::*;
    private import EgasArch_Common_Metadata::*;

    // =========================================================================
    // 1. Strongly-Typed Hardware Domain Enums & Base Resources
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

    part def ComputingResource {
        doc
        /* Abstract physical execution node with strongly-typed power/clock domains
         * for Reasoner-based CCF/FFI independence checks.
         */
        attribute powerDomain : PowerDomainKind;
        attribute clockDomain : ClockDomainKind;
        attribute asilCapability : AsilLevel;
    }

    // Physical Hardware Interface Ports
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
    // 2. Physical Communication Resources as Typed `connection def` (SPES 7.2.4/7.2.5)
    // =========================================================================
    abstract connection def CommunicationResource {
        doc
        /* Abstract physical bus or hardwired channel carrying encapsulated frames or
         * analog/discrete signals (mapped to Simulink Transport Delay).
         */
        attribute transportDelay : DurationQuantity;
        attribute hasEndToEndProtection : Boolean;
    }

    connection def <'BUS-CAN'> CanBusChannel :> CommunicationResource {
        doc
        /* Vehicle CAN bus carrying external ECU TorqueInterventionRequest frames
         * encapsulated with CRC checksum and aliveCounter (SM-04, SYSR-08).
         */
        :>> transportDelay = 2 [milli * s];
        :>> hasEndToEndProtection = true;
        attribute frameCycleTime : DurationQuantity = 10 [milli * s];
        end externalEnd : PhysicalBusPort;
        end ecuEnd : PhysicalBusPort;

        @SafetyMechanism {
            smId = "SM-CH-01";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::detection;
            elementKind = SmElementKind::physicalChannel;
            abstractionLevel = SmAbstractionLevel::physical;
            monitoringLevel = MonitoringLevel::L2;
            targetFaults = FaultModeKind::externalCanFault;
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e51", "EGAS-e108", "EGAS-e494"); }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "10 ms CAN cycle and 2 ms transport delay are pilot simulation parameters for SM-04.";
        }
    }

    connection def <'BUS-SPI'> SpiQnaChannel :> CommunicationResource {
        doc
        /* Dedicated SPI link between FunctionControllerMcu (L3_SW) and
         * MonitoringModuleAsic (L3_MM) carrying QnaQuestion / QnaAnswer frames (SM-05).
         */
        :>> transportDelay = 1 [milli * s];
        :>> hasEndToEndProtection = false;
        end mcuEnd : PhysicalBusPort;
        end asicEnd : ~PhysicalBusPort;

        @SafetyMechanism {
            smId = "SM-CH-02";
            kind = MechanismKind::questionAnswer;
            scope = SmScopeKind::detection;
            elementKind = SmElementKind::physicalChannel;
            abstractionLevel = SmAbstractionLevel::physical;
            monitoringLevel = MonitoringLevel::L3;
            targetFaults = FaultModeKind::controllerIntegrityFault;
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e340", "EGAS-e369"); }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale = "1 ms SPI Q&A transfer latency is a pilot simulation parameter for SM-05.";
        }
    }

    connection def <'BUS-ADC'> AnalogSensorChannel :> CommunicationResource {
        doc
        /* Dual-channel analog wiring + ADC conversion path for PVS1/2 and TPS1/2
         * (SM-01, SM-03).
         */
        :>> transportDelay = 1 [milli * s];
        :>> hasEndToEndProtection = false;
        end sensorEnd;
        end mcuEnd : ~AnalogLinePort;

        @SafetyMechanism {
            smId = "SM-CH-03";
            kind = MechanismKind::plausibility;
            scope = SmScopeKind::detection;
            elementKind = SmElementKind::physicalChannel;
            abstractionLevel = SmAbstractionLevel::physical;
            monitoringLevel = MonitoringLevel::L1;
            targetFaults = (
                FaultModeKind::pvsChannelDeviation, FaultModeKind::tpsPlausibilityDrift
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale = "1 ms ADC acquisition/filtering delay is a pilot simulation parameter.";
        }
    }

    connection def <'BUS-SO'> HardwiredShutOffLine :> CommunicationResource {
        doc
        /* Dedicated discrete hardware shut-off line to PowerOutputStageHw (L2 ICO
         * or L3 independent shut-off bypassing FunctionControllerMcu; SM-03, SM-05).
         */
        :>> transportDelay = 1 [milli * s];
        :>> hasEndToEndProtection = false;
        end sourceEnd : DiscreteShutOffPort;
        end targetEnd : ~DiscreteShutOffPort;

        @SafetyMechanism {
            smId = "SM-CH-04";
            kind = MechanismKind::hardwareShutOff;
            scope = SmScopeKind::reaction;
            elementKind = SmElementKind::physicalChannel;
            abstractionLevel = SmAbstractionLevel::physical;
            monitoringLevel = MonitoringLevel::L3;
            targetFaults = (
                FaultModeKind::throttleActuatorStuck, FaultModeKind::controllerIntegrityFault
            );
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e111", "EGAS-e127"); }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale =
                "Direct independent shut-off path bypassing the function controller is mandated by EGAS.";
        }
    }

    connection def <'BUS-DRV'> PowerDriveChannel :> CommunicationResource {
        doc
        /* Electrical power/PWM drive channel between MCU, PowerOutputStageHw, and
         * ThrottleActuatorHw / fuel injectors.
         */
        :>> transportDelay = 1 [milli * s];
        :>> hasEndToEndProtection = false;
        end driverEnd : PowerDrivePort;
        end loadEnd : ~PowerDrivePort;

        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale = "1 ms electrical drive propagation delay is a pilot simulation parameter.";
        }
    }

    // =========================================================================
    // 3. Computing, Power-Stage, Sensor & Actuator Hardware Nodes
    // =========================================================================
    part def <'HW-MCU'> FunctionControllerMcu :> ComputingResource {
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
            @SafetyMechanism {
                smId = "SM-PT-01";
                kind = MechanismKind::hardwareShutOff;
                scope = SmScopeKind::reaction;
                elementKind = SmElementKind::physicalPort;
                abstractionLevel = SmAbstractionLevel::physical;
                monitoringLevel = MonitoringLevel::L2;
                targetFaults = FaultModeKind::throttleActuatorStuck;
            }
        }

        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e76", "EGAS-e101", "EGAS-e127"); }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale = "Representative ASIL B MCU with MPU and dual ADC for EGAS L1/L2 software.";
        }
    }

    part def <'HW-L3'> MonitoringModuleAsic :> ComputingResource {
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
            @SafetyMechanism {
                smId = "SM-PT-02";
                kind = MechanismKind::hardwareShutOff;
                scope = SmScopeKind::reaction;
                elementKind = SmElementKind::physicalPort;
                abstractionLevel = SmAbstractionLevel::physical;
                monitoringLevel = MonitoringLevel::L3;
                targetFaults = FaultModeKind::controllerIntegrityFault;
            }
        }

        @SafetyMechanism {
            smId = "SM-HW-01";
            kind = MechanismKind::questionAnswer;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::hwElement;
            abstractionLevel = SmAbstractionLevel::physical;
            monitoringLevel = MonitoringLevel::L3;
            targetFaults = FaultModeKind::controllerIntegrityFault;
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e111", "EGAS-e339", "EGAS-e343"); }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale =
                "Physically independent monitoring module with separate clock/shut-off path is mandated by EGAS.";
        }
    }

    part def <'HW-PWR'> PowerOutputStageHw {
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

        @SafetyMechanism {
            smId = "SM-HW-02";
            kind = MechanismKind::hardwareShutOff;
            scope = SmScopeKind::reaction;
            elementKind = SmElementKind::hwElement;
            abstractionLevel = SmAbstractionLevel::physical;
            monitoringLevel = MonitoringLevel::L2;
            targetFaults = (
                FaultModeKind::torqueExcess, FaultModeKind::throttleActuatorStuck,
                FaultModeKind::externalCanFault, FaultModeKind::controllerIntegrityFault
            );
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e127", "EGAS-e403", "EGAS-e489"); }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale = "5 ms hardware power-stage switching time is a pilot simulation parameter.";
        }
    }

    part def <'HW-PED'> PedalSensorAssemblyHw {
        doc
        /* Dual-channel accelerator pedal sensor hardware (PVS1/PVS2) with electrically
         * separated analog channels (fault target monitored by SM-01, SYSR-16).
         */
        attribute asilCapability : AsilLevel = AsilLevel::B;
        attribute channelCount : Integer = 2;

        port pvsAnalogOut : AnalogLinePort;

        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e75", "EGAS-e95", "EGAS-e168"); }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale = "Dual-channel PVS assembly is mandated by EGAS SReq-01.";
        }
    }

    part def <'HW-THR'> ThrottleActuatorHw {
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
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale =
                "Dual-channel TPS and mechanical default spring return are mandated by EGAS SReq-02.";
        }
    }

    // =========================================================================
    // 4. Integrated Technical Hardware Platform Topology
    // =========================================================================
    part def <'TV-PLAT'> TechnicalEgasPlatform {
        doc
        /* Integrated physical hardware topology of the EGAS technical platform,
         * linking 5 hardware nodes directly via 10 typed CommunicationResource
         * connections (no redundant intermediate bus parts).
         */
        port vehicleCanIn : PhysicalBusPort;
        port engineSensorIn : ~AnalogLinePort;
        port fuelInjectorOut : PowerDrivePort;

        part pedalHw : PedalSensorAssemblyHw;
        part mcu : FunctionControllerMcu;
        part l3Asic : MonitoringModuleAsic;
        part powerStage : PowerOutputStageHw;
        part throttleHw : ThrottleActuatorHw;

        // Typed Physical Communication Connections (referenced by 03_EgasArch_Tv_Deployment)
        connection pvsAnalogBus : AnalogSensorChannel
            connect pedalHw.pvsAnalogOut to mcu.pvsAnalogIn;
        connection tpsAnalogBus : AnalogSensorChannel
            connect throttleHw.tpsAnalogOut to mcu.tpsAnalogIn;
        connection engineSensorBus : AnalogSensorChannel
            connect engineSensorIn to mcu.engineSensorIn;
        connection vehicleCanBus : CanBusChannel connect vehicleCanIn to mcu.canInterface;
        connection spiQnaBus : SpiQnaChannel connect mcu.spiQnaPort to l3Asic.spiQnaPort;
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

    part technicalEgasPlatform : TechnicalEgasPlatform;

    // =========================================================================
    // Ontology-Ready Hardware Independence Assertions (Reasoner Verification)
    // =========================================================================
    assert constraint l3HardwareDomainIndependence {
        doc
        /* MonitoringModuleAsic (L3_MM) must have distinct power and clock domains from
         * FunctionControllerMcu to mitigate ccfSharedEcu (EGAS-e339, e343).
         */
        technicalEgasPlatform.l3Asic.powerDomain != technicalEgasPlatform.mcu.powerDomain and
        technicalEgasPlatform.l3Asic.clockDomain != technicalEgasPlatform.mcu.clockDomain
    }
} // package EgasArch_Tv_Hardware
