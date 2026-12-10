package EgasArch_Needs_Concern {
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Obj_Objective::*;
    private import EgasArch_Needs_Stakeholder::*;
    private import EgasArch_Ctx_Context::egasContext;
    private import RequirementDerivation::*;

    metadata def GoalConflict;
    metadata def GoalContribution;

    // hard concerns refine SafeTorqueObjective, soft concerns refine ResponsiveTorqueObjective
    concern <'Concern-01'> unintendedAccelerationConcern {
        doc
        /* Occupants and the safety regulator are concerned that the engine accelerates without a driver request. */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
        stakeholder safetyRegulator : SafetyRegulator;
    }

    concern <'Concern-02'> hardwareFailureConcern {
        doc
        /* A sensor or actuator fault shall not cause unintended acceleration; a safe state shall be guaranteed. */
        subject egasSystem :> egasContext.egas;
        stakeholder safetyRegulator : SafetyRegulator;
    }

    concern <'Concern-03'> functionalSafetyConcern {
        doc
        /* Compliance with the functional safety standard shall be demonstrated so that faults do not injure people. */
        subject egasSystem :> egasContext.egas;
        stakeholder safetyRegulator : SafetyRegulator;
    }

    concern <'Concern-04'> torqueArbitrationConcern {
        doc
        /* Conflicting torque requests and simultaneous brake and accelerator operation shall not cost the driver control of the vehicle. */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
        stakeholder platformEngineer : PlatformEngineer;
    }

    concern <'Concern-05'> preciseControlConcern {
        doc
        /* The error between the requested torque and the engine torque shall be small and without delay. */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
    }

    concern <'Concern-06'> drivabilityAndResponseConcern {
        doc
        /* The vehicle shall respond to pedal input immediately and predictably, without jerk. */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
    }

    #GoalConflict dependency arbitrationConflictsDrivability
        from torqueArbitrationConcern
        to drivabilityAndResponseConcern {
        doc
        /* Brake override limits output at once and causes jerk. Safety wins; the jerk criterion is waived during the intervention. */
    }
    #GoalConflict dependency hardwareFailureConflictsDrivability
        from hardwareFailureConcern
        to drivabilityAndResponseConcern {
        doc
        /* A fault reaction cuts air and fuel at once and causes jerk. Safety wins once a critical fault is confirmed. */
    }
    #GoalContribution dependency preciseControlSupportsDrivability
        from preciseControlConcern
        to drivabilityAndResponseConcern {
        doc
        /* Less steady-state error and overshoot also reduce jerk during acceleration and deceleration. */
    }

    #derivation connection unintendedAccelerationFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> unintendedAccelerationConcern;
    }

    #derivation connection hardwareFailureFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> hardwareFailureConcern;
    }

    #derivation connection functionalSafetyFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> functionalSafetyConcern;
    }

    #derivation connection torqueArbitrationFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> torqueArbitrationConcern;
    }

    #derivation connection preciseControlFromResponsiveTorque {
        end #original egasObjective ::> ResponsiveTorqueObjective;
        end #derive concern ::> preciseControlConcern;
    }

    #derivation connection drivabilityAndResponseFromResponsiveTorque {
        end #original egasObjective ::> ResponsiveTorqueObjective;
        end #derive concern ::> drivabilityAndResponseConcern;
    }
} // package EgasArch_Needs_Concern
