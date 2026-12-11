# 🚗 EGAS (Electronic Throttle Control) System — SysML v2 Architecture Model

This project is an **OMG SysML v2** **MBSE (Model-Based Systems Engineering)** architecture model of an automotive Electronic Throttle Control (**EGAS**) system, covering Functional Safety and the 3-Level Monitoring Concept.

Composed of **38 `.sysml` files** (4 domain-separated semantic libraries + 7 architecture layers), the model provides end-to-end traceability from stakeholder needs and HARA/Safety Goal (`SG-01`) through Functional, Logical, and Technical (hardware/tasks/deployment) architectures, quantitative V&V, and stakeholder-tailored architecture views (`VW-01`–`VW-13`). Beyond static architectural specification, the model is designed to support **Simulink/Stateflow dynamic fault-injection simulation (`VW-10`, `VW-11`)** and **automated formal constraint reasoning and consistency auditing via a reasoner (`VW-12`)**.

## 📘 Methodology & Project Objectives

| Category                                      | Description                                                                                                                                                                                                                                                                   |
| --------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **SPES 2020 Framework**                       | Separates the system across four viewpoints (**Requirements**, **Functional**, **Logical**, **Technical**) and abstraction layers (Layer 0 Black-Box ↔ Layer 1 White-Box / L2 SUD).                                                                                           |
| **ISO 26262 & EGAS v6.0**                     | Structures the HARA-derived Safety Goal (`SG-01`, ASIL B), Functional Safety Requirements (`FSR-01`–`07`), and the EGAS 3-Level Monitoring Concept (**L1 Function Control / L2 Function Monitoring / L3 Controller Monitoring**) into five Safety Mechanisms (`LSM-01`–`05`). |
| **Domain-Separated Semantic Libraries**       | Isolates reusable metadata, enumerations, and domain concepts from project-specific models across four libraries (`FunctionalSafety`, `SystemArchitecture`, `SPES2020`, `Egas`).                                                                                              |
| **Simulink/Stateflow Simulation Integration** | Links logical/physical state transitions (`VW-10`) and fault-injection scenarios (`VW-11`) with Simulink/Stateflow dynamic simulation models to verify safety mechanism behavior and FDTI/FRTI responses.                                                                     |
| **Reasoner-Based Formal Inference & Audit**   | Enables automated formal reasoning and compliance auditing (`VW-12`) over quantitative timing budgets, fault propagation ontology (`VW-07`), Freedom From Interference (FFI), and V-Model traceability rules.                                                                 |

## 🎯 Safety Goals & Quantitative Targets

All quantitative thresholds are managed as a Single Source of Truth in `00_Common` catalogs (`Catalog_EgasStandard`, `Catalog_SafetyTargets`, `Catalog_RequirementTargets`).

| Category                          | Parameter                                           | Target Value                          | Notes                                                                                   |
| --------------------------------- | --------------------------------------------------- | ------------------------------------- | --------------------------------------------------------------------------------------- |
| **Safety Goal (`SG-01`)**         | ASIL / FTTI                                         | **ASIL B** / **1 s**                  | Prevention of unintended vehicle acceleration                                           |
| **L2 Function Monitoring (P1)**   | FDTI / FRTI                                         | **500 ms** / **300 ms**               | Includes **100 ms** SUD torque-excess confirmation time                                 |
| **L3 Controller Monitoring (P3)** | Q&A Cycle / FDTI / FRTI                             | **≤ 80 ms** / **240 ms** / **300 ms** | Minimum 10 distinct questions; shut-off after 3 consecutive wrong answers (`3 × 80 ms`) |
| **Sensor & Actuator Diagnostics** | PVS / TPS Deviation Limit                           | **5.0%** (**50 ms** confirmation)     | Throttle tracking error limit: **7.0%**                                                 |
| **External Requests & Control**   | Ext. Torque Timeout / Intervention / Pedal Response | **100 ms** / **50 ms** / **100 ms**   | Steady-state torque tracking error: **5.0%**; Limp-Home torque limit: **50 N·m**        |

## 🛡️ EGAS 3-Level Safety Mechanisms

| ID         | Monitoring Level                | Mechanism Name                        | Core Role                                                                                             |
| ---------- | ------------------------------- | ------------------------------------- | ----------------------------------------------------------------------------------------------------- |
| **LSM-01** | Level 1 (Function)              | `lsm01_PedalPlausibilityLimpHome`     | Detects dual pedal position sensor (PVS1/PVS2) plausibility deviation and triggers Limp-Home mode     |
| **LSM-02** | Level 2 (Function Monitoring)   | `lsm02_TorqueMonitoringSafeState`     | Compares actual vs. permissible torque via an independent torque model (SUD) and enforces Safe State  |
| **LSM-03** | Level 2 (Function Monitoring)   | `lsm03_ThrottleActuatorIcoEscalation` | Detects TPS/throttle actuator stuck or tracking faults and escalates to Injection Cut-Off (ICO)       |
| **LSM-04** | Level 2 (Function Monitoring)   | `lsm04_ExternalAndInputProtection`    | Monitors validity and timeout of external torque requests (e.g., ESP/TCU)                             |
| **LSM-05** | Level 3 (Controller Monitoring) | `lsm05_L3ControllerMonitoringShutOff` | Performs independent Q&A watchdog monitoring of MCU integrity and triggers the hardware shut-off path |

## 🗂️ Repository Directory & Package Structure (38 Files)

| Directory          | Files | Packages & Responsibilities                                                                                                                                                                                                                                           |
| ------------------ | ----- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Library/`         | 4     | `FunctionalSafetySemanticLibrary`, `SystemArchitectureSemanticLibrary`, `SPES2020SemanticLibrary`, `EgasSemanticLibrary` — Domain metadata, enumerations, and safety/architecture semantics                                                                           |
| `00_Common/`       | 9     | `Units`, `Enums`, `Signals`, `Faults`, `Metadata`, `Calc`, `Catalog_EgasStandard`, `Catalog_SafetyTargets`, `Catalog_RequirementTargets` — Shared types, fault ontology, and quantitative target catalogs                                                             |
| `01_Requirements/` | 11    | `Obj_Objective`, `Needs_Concern`, `Needs_Stakeholder`, `Safety_Goal` (`SG-01`), `Ctx_Context`, `Shr_Requirement` (`Shr-01`–`05`), `Shr_Fsr` (`FSR-01`–`07`), `Scn_Scenario`, `Beh_Behavior`, `Sysr_Requirement` (`SYSR-01`–`21`), `Sysr_L2Monitor` (`SUD-L2-01`–`06`) |
| `02_Functional/`   | 2     | `Fbb_Function` (Black-Box user functions `egasUf`), `Fwb_Function` (White-Box functional decomposition `egasUfWb`)                                                                                                                                                    |
| `03_Logical/`      | 4     | `Lbb_Logical` (Black-Box logical boundary), `Lwb_Logical` (White-Box logical architecture & `LSM-01`–`05`), `Lwb_L2Monitor` (L2 monitoring unit decomposition), `Lwb_Behavior` (Logical states & behaviors)                                                           |
| `04_Physical/`     | 4     | `Tv_Hardware` (MCU, L3 watchdog & shut-off hardware topology), `Tv_Tasks` (Real-time task & period model), `Tv_Deployment` (SW-to-HW allocation & FFI), `Tv_Scenarios` (Fault-injection & physical scenarios)                                                         |
| `05_VandV/`        | 2     | `Val_Validation` (`val-Sg-01`, `val-Shr-01`–`05`; 6 cases), `Ver_Verification` (`VER-SM01`–`05`, `VER-ARCH-01`–`02`, `VER-NOM-01`; 8 cases)                                                                                                                           |
| `06_Views/`        | 2     | `Viewpoints` (ISO/IEC/IEEE 42010 viewpoint definitions), `Views` (`VW-01`–`VW-13` stakeholder views and audit matrices)                                                                                                                                               |

## 📋 End-to-End Traceability

```mermaid
flowchart LR
    OBJ["Objectives & Concerns"] --> SG["SG-01 (ASIL B) / SHR (5)"]
    SG --> FSR["FSR-01~07 (7)"]
    FSR --> SYSR["SYSR-01~21 (21) & SUD-L2 (6)"]
    SYSR --> FV["Functional (FBB / FWB)"]
    FV --> LV["Logical (LBB / LWB / L2 Monitor)"]
    LV --> TV["Technical (HW / Tasks / Deployment)"]
    TV --> VV["V&V (6 Validation / 8 Verification)"]
    VV --> VW["Views (VW-01 ~ VW-13)"]
```

| Traceability Link                 | Primary Relationship   | Description                                                                                                                                |
| --------------------------------- | ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| Concerns → SG-01 / SHR            | `frame`, `#derivation` | Connects stakeholder concerns to the Safety Goal and Stakeholder Requirements                                                              |
| SG-01 / SHR → FSR → SYSR / SUD-L2 | `#derivation`          | Refines the Safety Goal and high-level requirements into System and L2 Monitor requirements                                                |
| SYSR / SUD-L2 → LV / TV           | `satisfy ... by ...`   | Maps satisfaction to SoI (`egas`), `ecu`, `l2MonitorSud`, and hardware deployment elements                                                 |
| LV / TV → V&V                     | `verify`, `objective`  | Links safety mechanism tests (`VER-SM01`–`05`), timing/FFI analyses (`VER-ARCH-01`–`02`), and nominal baseline verification (`VER-NOM-01`) |

## 🛠️ Verification & Validation (V&V) and Architecture Views

### V&V Framework (`05_VandV`)

- **Validation (`05_1_EgasArch_Validation`)**: Defines acceptance and validation cases for the Safety Goal (`val-Sg-01`) and five Stakeholder Requirements (`val-Shr-01`–`05`).
- **Verification (`05_2_EgasArch_Verification`)**:
  - Safety mechanism verification: `VER-SM01`–`VER-SM05` (fault injection and safe-state transition verification)
  - Quantitative architecture analysis: `VER-ARCH-01` (MCU frame schedulability and FDTI/FRTI timing budget analysis), `VER-ARCH-02` (L3 hardware domain independence / FFI and fault coverage analysis)
  - Nominal driving baseline verification: `VER-NOM-01`

### Architecture View Catalog (`06_Views`)

| View ID            | View Name                                      | Primary Exposed Elements                                                                 |
| ------------------ | ---------------------------------------------- | ---------------------------------------------------------------------------------------- |
| `VW-01`            | Context Boundary View                          | `egasContext` black-box boundary and external actor interfaces                           |
| `VW-02` (`a`–`f`)  | Operational & UC Sequence Views                | Use cases UC1–UC5 and common sequence scenarios                                          |
| `VW-03-1` / `03-2` | FBB / FWB Decomposition Views                  | Functional black-box (`egasUf`) and white-box (`egasUfWb`) decomposition                 |
| `VW-04-1`–`04-3`   | Logical System / ECU / L2 SUD Views            | Logical architecture, ECU internal structure, and L2 monitoring unit details             |
| `VW-05`            | Hardware Topology View                         | Physical topology of MCU, L3 watchdog, and hardware shut-off paths                       |
| `VW-06` – `VW-09`  | Safety Trace / Fault / SM Catalog / Deployment | Safety traceability matrix, fault propagation ontology, SM catalog, and SW-HW deployment |
| `VW-10` / `VW-11`  | Stateflow / Simulink Fault Injection Views     | State transition behavior and Simulink fault-injection simulation flows                  |
| `VW-12` / `VW-13`  | Formal Audit & V-Model Compliance Matrices     | Reasoner-based formal audit matrix and V-Model compliance status                         |

## 👤 Author & Standards Compliance

- **Author**: **Chu Suho** (`author = ProjectMember::suhoChu`)
- **Standards Compliance**: All models in this repository conform to the **OMG SysML v2** textual specification and are verified for syntax validation and visualization in **SysIDE**.
