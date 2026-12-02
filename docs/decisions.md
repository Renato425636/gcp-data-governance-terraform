# Design decisions

Short records of the choices that shape these modules. Each one names the alternative that was rejected.

## 1. Sensitivity is declared on the column, not inferred

**Decision.** A table definition lists `sensitivity` next to each column. The module maps it to a policy tag.

**Why.** The person who adds a column knows what it holds. Putting the classification in the same diff as the column means code review sees both together, and a column cannot be merged unclassified by accident if the reviewer checks the `tagged_columns` output.

**Rejected.** Auto-tagging from DLP findings. DLP is probabilistic and samples rows, so it is a safety net (decision 5), not the source of truth.

## 2. Masked or denied, never silently null

**Decision.** A class either has a masking rule (masked readers see a transformed value) or none (everyone without a clear-text grant gets an access error).

**Why.** `ALWAYS_NULL` masking makes a missing grant look like missing data, and dashboards quietly show empty values. An explicit error surfaces the problem the first time someone queries the column.

**Rejected.** Defaulting every class to `ALWAYS_NULL`.

## 3. One customer-managed key per data domain

**Decision.** `kms-cmek` creates one key per domain and the dataset and its tables use it.

**Why.** Blast radius. Disabling a key is the fastest way to cut off a compromised domain, and destroying it crypto-shreds that domain only. A single platform-wide key turns either action into an outage.

**Trade-off.** More keys to rotate and audit. Rotation is automatic (90 days by default) and keys carry `data_domain` labels, so the cost is low.

## 4. Groups and service accounts only

**Decision.** `governed-dataset` rejects `user:` principals in `access`.

**Why.** Grants to individuals outlive the reason they were made. Group membership is managed in one place, follows joiners and leavers, and shows up in access reviews.

## 5. DLP as a sampled, scheduled safety net

**Decision.** One job trigger per table, sampling 10% of rows daily, writing findings to a governance dataset.

**Why.** Full scans of large tables are expensive and add little: if a column holds CPFs, a 10% sample finds them. Findings in BigQuery can be joined against `INFORMATION_SCHEMA.COLUMN_FIELD_PATHS` to list columns with personal data and no policy tag, which is the report that matters.

**Rejected.** Scanning on every load. It couples ingestion latency to DLP quotas.

## 6. Tested without a cloud account

**Decision.** Module behaviour is covered by `terraform test` with `mock_provider "google"`.

**Why.** The interesting logic here is in `for` expressions and validation rules: which column gets which tag, which class gets a data policy, which inputs are refused. That logic is deterministic and should be tested on every commit, for free, without a sandbox project.
