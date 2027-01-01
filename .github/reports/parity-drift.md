## Web parity drift

0 breaks, 8 drifts, over 15 of 15 endpoints.

### Drift

The view still renders, but it no longer agrees with the web app.

| route | where | what |
| --- | --- | --- |
| `/payroll/` | `records[].person` | the web app publishes this but `AuthorizedSalaryRecord` has no property for it, so the view ignores it _(×361)_ |
| `/cannabis/` | `—` | the web app's navigation offers `/cannabis/` and the app's route table does not, so the page is unreachable from the app — not even as a web fallback |
| `/payroll/` | `records[].h` | the web app publishes this but `PayrollParityRecord` has no property for it, so the view ignores it _(×4444)_ |
| `/payroll/` | `records[].j` | the web app publishes this but `PayrollParityRecord` has no property for it, so the view ignores it _(×154)_ |
| `/payroll/` | `records[].listed2025` | the web app publishes this but `SalaryRaiseRecord` has no property for it, so the view ignores it _(×47)_ |
| `/payroll/` | `records[].listed2026` | the web app publishes this but `SalaryRaiseRecord` has no property for it, so the view ignores it _(×3)_ |
| `/payroll/` | `summary.topRaises[].how` | the web app publishes this but `SalaryComparisonDocument.TopRaise` has no property for it, so the view ignores it _(×6)_ |
| `/tax-bill/` | `lookup` | the web app publishes this but `TaxBillParityDocument` has no property for it, so the view ignores it |

### Notes

Nothing to do.

| route | where | what |
| --- | --- | --- |
| `/candidate-watch/` | `races[].candidates[].party` | CandidateParty.spelledOut(_:) and .tint(_:) in CandidateWatchParityView.swift handles "R", "C", which no longer appears in the data |

