## Web parity drift

0 breaks, 3 drifts, over 15 of 15 endpoints.

### Drift

The view still renders, but it no longer agrees with the web app.

| route | where | what |
| --- | --- | --- |
| `/fiscal-history/` | `—` | the web app's navigation offers `/fiscal-history/` and the app's route table does not, so the page is unreachable from the app — not even as a web fallback |
| `/payroll/` | `records[].h` | the web app publishes this but `PayrollParityRecord` has no property for it, so the view ignores it _(×4444)_ |
| `/tax-bill/` | `lookup` | the web app publishes this but `TaxBillParityDocument` has no property for it, so the view ignores it |

### Notes

Nothing to do.

| route | where | what |
| --- | --- | --- |
| `/candidate-watch/` | `races[].candidates[].party` | CandidateParty.spelledOut(_:) and .tint(_:) in CandidateWatchParityView.swift handles "R", "C", which no longer appears in the data |

