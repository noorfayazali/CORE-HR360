 # Enterprise HRMS Design & Architecture Document

## 1. Executive Summary
This document outlines the architecture, database schema, and operational workflows for the Enterprise HRMS system. The system is designed to be a "Production-Ready" corporate solution, supporting multi-company configurations, complex payroll rules, and comprehensive employee lifecycle management.

## 2. Modular Architecture 

### 2.1 High-Level Architecture
The application follows a **Modular Monolith** architecture, ready for microservices migration. It uses a **Layered Architecture** pattern:

*   **Presentation Layer (UI)**: Flutter Widgets (Screens, Components).
*   **Business Logic Layer (Services)**: Discrete services implementing business rules (e.g., `PayrollService`, `LeaveService`).
*   **Data Access Layer (Repositories/DAO)**: `UnifiedDatabaseService` (to be refactored into Repositories) handling SQLite/Supabase interactions.
*   **Data Layer**: SQLite (Local) / Supabase (Cloud).

### 2.2 Core Modules
1.  **Identity & Access Management (IAM)**: Auth, RBAC, Multi-tenancy.
2.  **Core HR (HRM)**: Employee Master, Org Structure.
3.  **Workforce Management**: Attendance, Shifts, Leaves.
4.  **Compensation & Benefits**: Payroll, Claims, Taxation.
5.  **Talent Management**: Recruitment, Onboarding, Performance.
6.  **HRD & Learning**: Training, Skills, Succession.
7.  **Analytics & Strategy**: McKinsey 7-S, Dashboards.
8.  **System Core**: Config, Audit, Notifications, Workflows.

## 3. Database Schema Updates

The current `UnifiedDatabaseService` contains the foundational schema. We recommend the following enhancements for "Production-Grade" robustness.

### 3.1 New/Updated Tables

#### `companies` (Enhanced)
*   `fiscal_year_start` (TEXT): e.g., "04-01"
*   `currency_code` (TEXT): e.g., "USD", "INR"
*   `date_format` (TEXT)

#### `calculation_rules` (Enhanced for Logic)
*   `rule_code` (TEXT UNIQUE): e.g., "HRA_TIER_1" for stable lookups.
*   `dependency_rules` (TEXT): JSON array of rule_codes this rule depends on.
*   `trigger_event` (TEXT): e.g., "ON_PAYROLL_RUN", "ON_LEAVE_APPLY".

#### `payroll_components` (New - Standardized)
Separates the "structure" from the "definition".
*   `id` (PK)
*   `code` (TEXT): e.g., "BASIC", "HRA"
*   `name` (TEXT)
*   `type` (TEXT): "EARNING", "DEDUCTION", "STATUTORY"
*   `is_taxable` (BOOL)
*   `calculation_type` (TEXT): "FLAT", "PERCENTAGE", "FORMULA"
*   `formula_rule_id` (FK -> calculation_rules)

#### `payroll_run` (New - Batch Processing)
*   `id` (PK)
*   `company_id` (FK)
*   `period_start` (DATE)
*   `period_end` (DATE)
*   `status` (ENUM): "DRAFT", "PROCESSING", "LOCKED", "PUBLISHED"
*   `processed_count` (INT)
*   `total_payout` (REAL)
*   `approved_by` (FK -> employees)

## 4. Workflows

### 4.1 Leave Application & Approval
1.  **Initiation**: Employee submits request.
    *   *Validation*: Balance check, collision check, policy rules (min days notice).
2.  **Routing**: System determines approver based on `approval_hierarchy` (Reporting Manager -> Dept Head).
3.  **Notification**: Approver receives Email/Push.
4.  **Action**: Approver Approves/Rejects.
    *   *If Approved*: Deduct balance (tentative -> confirmed).
    *   *If Rejected*: Release tentative hold.
5.  **Completion**: Employee notified. status updated.

### 4.2 Payroll Processing (The "Run")
1.  **Pre-Validation Constraint Check**:
    *   Check all active employees have a `salary_structure`.
    *   Check all `attendance` records for the period are "Locked/Finalized".
2.  **Calculation Phase (Parallelized)**:
    *   For each employee:
        *   Calculate `payable_days` (Total - Absent + Paid Leave + Holidays).
        *   Compute `Basic` (Pro-rata).
        *   Compute `Allowances` (Fixed or Formula).
        *   Compute `Gross`.
        *   Compute `Statutory Deductions` (PF, Tax).
        *   Compute `Net Pay`.
3.  **Review Phase**:
    *   Generate "Variance Report" (Difference from last month).
    *   HR Manager approves the "Run".
4.  **Finalization**:
    *   Lock records.
    *   Generate Payslip PDFs.
    *   (Optional) Bank Transfer File generation.

## 5. API / Service Structure

Since this is a Flutter Desktop app with local DB, "APIs" are Service Class public methods.

### 5.1 `CalculationService`
*   `evaluate(context, rule_code)`: Generic evaluator.
*   `runPayroll(companyId, period)`: Batch job runner.
*   `simulateSalary(employeeId, structure)`: For "What-if" analysis.

### 5.2 `ValidationService`
*   `validateLeaveRequest(request)`: Returns list of violations.
*   `validatePayrollReadiness(companyId, period)`: Returns integrity checks.

### 5.3 `WorkflowService`
*   `submitRequest(entityType, entityId, payload)`: Starts a workflow.
*   `approveRequest(requestId, approverId, comment)`
*   `rejectRequest(requestId, approverId, reason)`

## 6. Corporate Calculation Standards (Formulas)

We define a **Rule Syntax** for the engine (to be implemented in `CalculationEngineService`).

**Syntax**: `Variable operation Variable` (Standard PEMDAS)
**Variables**: `BASIC`, `DA`, `HRA`, `ATTENDANCE_DAYS`, `LWP_DAYS`.

### Examples:
1.  **Loss of Pay (LOP)**
    ```
    (MonthlyFixedSalary / DaysInMonth) * LWP_DAYS
    ```
2.  **HRA (House Rent Allowance)**
    ```
    MIN(
      0.50 * BASIC, 
      ACTUAL_RENT - (0.10 * BASIC)
    )
    ```
3.  **Pro-Rata Basic**
    ```
    (FixedBasic / DaysInMonth) * PayableDays
    ```

## 7. Dashboard Structure

### 7.1 CEO / Strategy Dashboard
*   **KPIs**: Revenue per Employee, Attrition Rate (YoY), 7-S Alignment Score.
*   **Charts**: 
    *   "Headcount Trend" (Line)
    *   "Department Cost Distribution" (Pie)
    *   "Strategy Execution Status" (Gauge)

### 7.2 HR Operation Dashboard
*   **Alerts**: "5 Employees Absent > 3 days", "Payroll Cutoff in 2 days".
*   **Lists**: "Pending Leave Approvals", "Expiring Contracts".

## 8. Development Plan (Next Steps)
1.  **Refactor Database**: Implement the `companies` and `payroll_components` enhancements.
2.  **Upgrade Logic**: Rewrite `CalculationEngineService` to support the new Rule Syntax and dependencies.
3.  **UI Updates**: Build the "Configuration Screens" for Rules and Policies (currently simplified/missing).
