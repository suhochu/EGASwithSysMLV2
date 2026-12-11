package EgasArch_Common_Catalog_RequirementTargets {
    private import EgasArch_Common_Units::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SI::*;

    attribute steadyStateTrackingLimit : PercentQuantity = 5.0 as PercentQuantity {
        @SourceRef { document = "Legacy SHR-02-1 (Tier 1 supplier interview)"; }
    }

    attribute interventionResponseBudget : DurationQuantity = 50 [milli * s] {
        @SourceRef { document = "Legacy SHR-04 (chassis control meeting minutes)"; }
    }

    attribute pedalResponseBudget : DurationQuantity = 100 [milli * s] {
        @SourceRef { document = "Legacy SHR-08 (vehicle dynamics and ergonomics guidelines)"; }
    }

    attribute limpHomeTorqueLimit : TorqueQuantity = 50 [N * m] {
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e445", "EGAS-e446", "EGAS-e447", "EGAS-e448", "EGAS-e449", "EGAS-e450",
                "EGAS-e451", "EGAS-e452", "EGAS-e453", "EGAS-e454", "EGAS-e455", "EGAS-e456",
                "EGAS-e457", "EGAS-e458", "EGAS-e459", "EGAS-e460", "EGAS-e461", "EGAS-e462",
                "EGAS-e463", "EGAS-e464", "EGAS-e465",
            );
        }
    }
} // package EgasArch_Common_Catalog_RequirementTargets
