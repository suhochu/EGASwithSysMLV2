package EgasArch_Common_Enums {
    enum def AsilLevel {
        enum QM;
        enum A;
        enum B;
        enum C;
        enum D;
    }

    enum def SeverityClass {
        enum S0;
        enum S1;
        enum S2;
        enum S3;
    }

    enum def ExposureClass {
        enum E0;
        enum E1;
        enum E2;
        enum E3;
        enum E4;
    }

    enum def ControllabilityClass {
        enum C0;
        enum C1;
        enum C2;
        enum C3;
    }

    enum def MonitoringLevel {
        enum L1;
        enum L2;
        enum L3;
    }

    enum def FaultClass {
        enum singlePoint;
        enum residual;
        enum dualPointDetected;
        enum dualPointLatent;
        enum safe;
    }

    enum def DefectState {
        enum assumed;
        enum confirmed;
    }

    enum def ReactionKind {
        enum limpHome;
        enum injectionCutOff;
        enum softwareReset;
        enum hardwareReset;
        enum powerStageShutoff;
    }

    enum def ValueStatusKind {
        enum 'standard';
        enum project;
        enum pilotAssumed;
        enum tbd;
        enum reviewed;
    }

    enum def GoalKind {
        enum hard;
        enum soft;
    }

    enum def GoalRefinementKind {
        enum AND;
        enum OR;
    }

    enum def ScenarioKind {
        enum main;
        enum alternative;
        enum exception;
    }

    enum def SafetyRequirementLevel {
        enum FSR; // Functional Safety Requirement
        enum TSR; // Technical Safety Requirement
        enum SSR; // System Safety Requirement
        enum HSR; // Hardware Safety Requirement
    }

    enum def AsilOrigin {
        enum inherited;
        enum decomposed;
    }

    enum def MechanismKind {
        enum plausibility;
        enum monitor;
        enum questionAnswer;
        enum hardwareShutOff;
    }

    enum def SmScopeKind {
        enum detection;
        enum reaction;
        enum endToEnd;
    }

    enum def SmElementKind {
        enum hwElement;
        enum swTask;
        enum physicalPort;
        enum physicalChannel;
        enum logicalChain;
        enum deploymentChain;
    }

    enum def SmAbstractionLevel {
        enum logical;
        enum physical;
        enum deployment;
    }

    enum def FaultModeKind {
        enum pvsChannelDeviation;
        enum tpsPlausibilityDrift;
        enum throttleActuatorStuck;
        enum torqueExcess;
        enum externalCanFault;
        enum controllerIntegrityFault;
    }

    enum def SafetyGoalId {
        'SZ-01';
        'SZ-02';
        'SZ-03';
        'SZ-04';
    }

    enum def InterventionKind {
        enum absolute;
        enum relative;
    }
} // package EgasArch_Common_Enums
