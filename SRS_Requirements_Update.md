# Software Requirements Specification (SRS) - HR360 Enterprise Module

## 1. Introduction
This section outlines the new enhancements and compliances added to the Leave Management and Payroll Modules of the HR360 Enterprise System.

## 2. Dynamic Leave Management System

### New Leave Types Implemented
The system has transitioned from a statically hardcoded set of leaves to a fully 15-class, dynamically managed corporate structure directly powered by the SQLite persistence engine. The newly supported leaves include:
- **Bereavement Leave**
- **Marriage Leave**
- **Study Leave**
- **Sabbatical Leave**
- **Unpaid Leave (LOP)**
- **Birthday Leave**
- **Adoption Leave**
- **Voting / Election Leave**

### Compliance Update (Indian Maternity Benefit Act)
- **Maternity Leave** is now automatically defaulted to **26 weeks (182 days)** exactly conforming to Indian labor law statutes.
- Validations exist to firmly prevent any application beyond the stated quota.
- Ensure this leave type runs as fully paid against the primary payroll engine.
- *Policy Note:* "As per Indian law, maternity leave is 26 weeks (182 days)."

### Admin Configuration Features
- **Leave Operations Module:** Integrated under `LeaveSettingsScreen` for HR/Admin users.
- Allows admins to dynamically activate/deactivate leave policies, edit `max_days` (Annual Quotas), declare if the leave is paid/unpaid, and inject conditional eligibility rules (e.g. `years_of_service >= 3`).
- All configurations persist via real-time SQLite updates preventing manual script intervention.

## 3. Payroll Integration (LOP - Loss of Pay)
- LWP (Unpaid Leaves) triggers automatic background calculations over the active `CalculationEngineService`.
- **Deduction Formula Executed:** `salary_deduction = (gross_salary / days_in_month) * lop_days`
- **Isolation Principle:** LOP records exclusively impact the `LWP` ledger. They do **not** reduce an employee's Earned Leave (EL), Sick Leave (SL), or any paid leave balance.
- **Audit Logging:** Every LOP payroll execution injects an immutable record directly into the `audit_logs` tracking the exact deduction amount against the specific payroll pipeline.
