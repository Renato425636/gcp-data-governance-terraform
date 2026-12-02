# gcp-data-governance-terraform

[![ci](https://github.com/Renato425636/gcp-data-governance-terraform/actions/workflows/ci.yml/badge.svg)](https://github.com/Renato425636/gcp-data-governance-terraform/actions/workflows/ci.yml)
![Terraform](https://img.shields.io/badge/Terraform-%E2%89%A51.6-7B42BC?logo=terraform&logoColor=white)
![Google Cloud](https://img.shields.io/badge/Google_Cloud-BigQuery_%C2%B7_KMS_%C2%B7_DLP-4285F4?logo=googlecloud&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-informational)

<img src="docs/cover.png" alt="gcp-data-governance-terraform" width="100%">

Terraform modules that make a BigQuery dataset **governed by default**: every sensitive column carries a policy tag, every table is encrypted with a customer-managed key, access goes to groups instead of people, and a scheduled DLP scan reports the personal data nobody tagged.

This is a reference implementation written from scratch with synthetic data. It encodes patterns I use when running data platforms on GCP, with none of an employer's code or configuration.

## The problem it solves

Governance usually fails in the gap between policy and practice. The policy says "CPF is restricted"; in practice a new table lands with a `cpf` column and nothing attached to it. These modules close that gap by making the safe path the default path:

| Risk | How the modules handle it |
|---|---|
| A sensitive column ships without protection | Columns declare a `sensitivity` class, and the module turns it into a policy tag. Readers of that column need an explicit grant. |
| Analysts need the data, but not the identity | Each class picks a BigQuery masking rule (SHA-256, last four characters, null). Masked readers see the masked value; everyone else is denied. |
| Encryption keys shared across unrelated data | One CMEK per data domain. Revoking or destroying a domain's key affects only that domain. |
| Access granted to individuals and never removed | Dataset access accepts groups and service accounts only. Input validation rejects `user:` principals. |
| Personal data that nobody knew was there | A DLP job trigger samples each table on a schedule and writes findings to BigQuery. |

## Architecture

```mermaid
flowchart LR
  subgraph kms[kms-cmek]
    K1[(customer-cmek)]
    K2[(governance-cmek)]
  end

  subgraph tax[policy-taxonomy]
    T[Taxonomy: data-sensitivity] --> P1[pii_direct]
    T --> P2[pii_contact]
    T --> P3[financial]
    P1 -.-> M1[[Mask: SHA256]]
    P2 -.-> M2[[Mask: LAST_FOUR]]
  end

  subgraph ds[governed-dataset]
    D[(customer_curated)] --> TB[dim_customer]
    TB -- cpf, email --> P1
    TB -- phone --> P2
    TB -- credit_limit --> P3
  end

  subgraph dlp[dlp-scanning]
    J[Daily job trigger] -->|samples 10%| TB
    J --> F[(governance_findings.dlp_findings)]
  end

  K1 --> D
  K2 --> F
```

## Who sees what

For the `customer-domain` example, the same `SELECT cpf, phone, credit_limit FROM dim_customer` returns:

| Principal | `cpf` | `phone` | `credit_limit` |
|---|---|---|---|
| `customer-support` service account | clear text | denied | denied |
| `group:crm-ops` | denied | clear text | denied |
| `group:analytics` | SHA-256 hash | last 4 digits | denied |
| `group:risk` | denied | denied | clear text |

Denied columns raise an access error, so queries must select only what the principal may read. That is deliberate: a silent `NULL` hides a missing grant.

## Modules

| Module | Creates |
|---|---|
| [`kms-cmek`](modules/kms-cmek) | Key ring, one rotating key per domain, BigQuery service agent grant. Keys have `prevent_destroy`. |
| [`policy-taxonomy`](modules/policy-taxonomy) | Taxonomy, one policy tag per class, masking data policies, clear-text and masked reader bindings. |
| [`governed-dataset`](modules/governed-dataset) | CMEK dataset with ownership labels, group-only access, tables whose sensitive columns are tagged. |
| [`dlp-scanning`](modules/dlp-scanning) | Inspect template (CPF, CNPJ, e-mail, phone, card) and a scheduled job trigger per table. |

## Usage

```hcl
module "taxonomy" {
  source        = "github.com/Renato425636/gcp-data-governance-terraform//modules/policy-taxonomy"
  project_id    = "my-project"
  location      = "southamerica-east1"
  taxonomy_name = "data-sensitivity"

  sensitivity_classes = {
    pii_direct = {
      description    = "Directly identifies a person."
      masking_rule   = "SHA256"
      masked_readers = ["group:analytics@example.com"]
    }
  }
}
```

A complete domain, wiring all four modules together, is in [`examples/customer-domain`](examples/customer-domain).

## Quality gates

Every push runs:

- `terraform fmt -check` and `terraform validate` on every module and example;
- `terraform test` with a **mocked Google provider**, so the module logic is tested without credentials or cloud cost (policy tags land on the right columns, deny-only classes get no data policy, `user:` principals and malformed ids are rejected);
- `tflint` with the Google ruleset;
- `checkov` security scan, with no failed checks.

Run the same locally:

```bash
make check      # fmt, validate, test
make security   # checkov
```

## Design decisions

The reasoning behind the main choices (why one key per domain, why deny instead of null, why groups only, why sample DLP scans) is in [`docs/decisions.md`](docs/decisions.md).

## Related writing

- [Removing PII from analytical queries without slowing teams down](https://renato425636.github.io/blog/pii-nas-consultas/)
- [Sharing data across 15 teams without copying tables](https://renato425636.github.io/blog/compartilhar-sem-copiar/)

## Author

**Renato Parente**, Data Engineer · São Paulo, Brazil

[Portfolio](https://renato425636.github.io/) · [Blog](https://renato425636.github.io/blog/) · [LinkedIn](https://linkedin.com/in/renato-assis-schiavon-parente) · [GitHub](https://github.com/Renato425636) · renatoassisparente@gmail.com

## License

MIT
