# 🟩 ServiceNow **Transform Map** Terraform Module

> **Manages an import transform map (`sys_transform_map`) and its field-mapping entries (`sys_transform_entry`) as one composite unit — the mapping that moves import-set rows into a target table, with data-integrity defaults (mandatory-field enforcement, no business-rule firing, no empty-field copy) baked in.** Built for the `tylerhatton/servicenow` provider **v0.11.x**.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.5-7B42BC)
![servicenow](https://img.shields.io/badge/servicenow-0.11.x-81B5A1)
![module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![type](https://img.shields.io/badge/type-composite-8957E5)
![resources](https://img.shields.io/badge/resources-2-2E7D32)

---

## 🧩 Overview

- 🗺️ Creates a **transform map** (`servicenow_transform_map.this`) — the keystone record that binds a **source (staging) table** to a **target table**.
- 🧷 Creates any number of **transform entries** (`servicenow_transform_entry.this`) via `for_each` — one field mapping per entry, each wired to the map's `sys_id` automatically.
- 🛡️ **Data-integrity defaults:** `enforce_mandatory_fields = "error"` (reject incomplete rows), `copy_empty_fields = false` (never blank a populated target field), `run_business_rules = false` (a bulk import does **not** fire per-record server automation unless you opt in).
- 🎯 **Scoped, not Global:** the map and every entry take an explicit application `scope` (sys_scope sys_id) so records never silently land in the Global scope.
- 🔑 Emits the keystone **`sys_id`** plus `name`, both tables, and a map of every entry's `sys_id` for downstream references, audit, and `terraform import`.

> 💡 **Why it matters:** A transform map is where dirty import-set data becomes system-of-record data. Getting `coalesce` or mandatory-field enforcement wrong silently duplicates, overwrites, or corrupts records — this module makes the safe choice the default and the unsafe choice an explicit opt-in.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits in the family

```mermaid
flowchart LR
 APP["terraform-servicenow-application<br/>(scope sys_id)"]
 TBL["terraform-servicenow-table<br/>(source + target table names)"]
 TM["terraform-servicenow-transform-map<br/>map + entries"]
 IMP["Imports / references<br/>(sys_id consumers)"]
 APP -->|scope| TM
 TBL -->|source_table| TM
 TBL -->|target_table| TM
 TM -->|sys_id, name, entry_sys_ids| IMP
 style TM fill:#81B5A1,color:#fff
```

A transform map moves import-set rows into a target table, so **both** tables it references are ordinary ServiceNow tables — `terraform-servicenow-table` is the upstream source for the **source (staging) table name** as well as the **target table name** whenever either is custom-built rather than a platform baseline table (e.g. `incident`). This module **consumes** those table names and the application `scope` sys_id from `terraform-servicenow-application`, and **emits** its keystone `sys_id` to anything that references the map by sys_id (imports, references, audit).

---

## 🧬 What this module builds

```mermaid
flowchart TD
 subgraph M["terraform-servicenow-transform-map"]
 K["servicenow_transform_map.this<br/>(sys_transform_map)<br/>keystone"]
 E["servicenow_transform_entry.this<br/>(sys_transform_entry)<br/>for_each over var.entries"]
 end
 K -->|"map = this.id (sys_id)"| E
 K -.->|scope| SCOPE["sys_scope (application)"]
 K -.->|source_table| SRC["import-set staging table"]
 K -.->|target_table| TGT["target table"]
 style K fill:#81B5A1,color:#fff
 style E fill:#81B5A1,color:#fff
```

| Resource | Backing table | Cardinality | Role |
|---|---|---|---|
| `servicenow_transform_map.this` | `sys_transform_map` | one (keystone, named `this`) | Binds source → target table; carries map-level options |
| `servicenow_transform_entry.this` | `sys_transform_entry` | `for_each` over `var.entries` | One field mapping each; references the map by `sys_id` |

Both resources are **flat attribute records** — there are no nested provider blocks, so the module contains **no `dynamic` blocks**. Entries reference the map by `sys_id`, which makes Terraform create the map before any entry implicitly.

---

## ✅ Provider / Versions

| Requirement | Version |
|---|---|
| Terraform | `>= 1.5.0` |
| `tylerhatton/servicenow` | `= 0.11.0` (pinned exactly — provider is pre-1.0) |

> ⚠️ The provider is **pre-1.0**; this module pins `= 0.11.0` exactly. Vet every upgrade — argument names and defaults can change between minor versions. The module declares only the provider **requirement** (no `provider {}` block) — the caller configures the instance and basic-auth credentials.

---

## 🔑 Required ServiceNow Roles

| Role | Required for | Notes |
|---|---|---|
| `admin` | Create/manage transform maps and entries | Table-level configuration on `sys_transform_map` / `sys_transform_entry`. |
| `import_admin` | Manage import / transform configuration | **Narrower** role for import-set / transform administration — prefer this over `admin` where it suffices. |

> ℹ️ Use a **dedicated least-privilege integration user**, not a personal or all-powerful admin login. Scope its roles to exactly the records this module manages.

---

## 📋 ServiceNow Prerequisites

- 🎯 **Target table must exist** before the map is applied — manage it with **`terraform-servicenow-table`** (or confirm a baseline table such as `incident` / `cmdb_ci`).
- 📥 **Import-set (staging) table** for the source data must exist (e.g. `u_imp_my_data`).
- 🧱 **Target application scope decided** — pass its `sys_scope` sys_id as `scope` (e.g. from `terraform-servicenow-application`), never silently Global.

---

## 📁 Module Structure

```text
terraform-servicenow-transform-map/
├── providers.tf # terraform{} + required_providers (servicenow = 0.11.0); no provider {} block
├── variables.tf # typed inputs: identity, required args, optional config, entries map last
├── main.tf # servicenow_transform_map.this + servicenow_transform_entry.this (for_each)
├── outputs.tf # sys_id (primary), name, source_table, target_table, entry_sys_ids, entry_target_fields
├── README.md # this file
└── SCOPE.md # composite scope, roles, prerequisites, cross-module contract
```

---

## ⚙️ Quick Start

```hcl
# Caller configures the provider from env / secret store — never inside the module.
# SERVICENOW_INSTANCE_URL / SERVICENOW_USERNAME / SERVICENOW_PASSWORD (sub-prod instance)
provider "servicenow" {}

module "incident_import_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Imported Incidents"
  source_table = "u_imp_incident"
  target_table = "incident"

  # Explicit scope from a sibling scoped application — never silently Global.
  scope = module.application.sys_id

  entries = {
    short_desc = {
      target_field = "short_description"
      source_field = "u_summary"
    }
    number = {
      target_field = "number"
      source_field = "u_ref"
      coalesce     = true # match existing incidents on number → UPDATE instead of INSERT
    }
  }
}
```

---

## 🔌 Cross-Module Contract

### Consumes

| Input | Type | Source module |
|---|---|---|
| `source_table` | `string` | `terraform-servicenow-table.name` — the import-set staging table, when it is custom-built (otherwise any existing staging table name) |
| `target_table` | `string` | `terraform-servicenow-table.name` — the destination table for the transform |
| `scope` | `string` | `terraform-servicenow-application.sys_id` — the scope the map belongs to |

### Emits

| Output | Description | Consumed by |
|---|---|---|
| `sys_id` | sys_id of the transform map (**instance-specific**) | Imports, references |
| `name` | Transform map name | References |
| `source_table` | Source (staging) table the map reads from | Audit |
| `target_table` | Target table the map writes into | Audit |
| `entry_sys_ids` | Map of entry key → `sys_id` (`sys_transform_entry`) | Audit, imports |
| `entry_target_fields` | Map of entry key → `target_field` | Audit of what each mapping populates |

---

## 📚 Example Library

<details>
<summary><strong>1 · Minimal — map with no entries</strong></summary>

```hcl
module "stage_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Staging Map"
  source_table = "u_imp_staging"
  target_table = "u_target"
}
```
A map with an empty `entries = {}` is valid — useful to create the map first and add mappings in a later change.
</details>

<details>
<summary><strong>2 · Basic field mappings (source_field → target_field)</strong></summary>

```hcl
module "user_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Imported Users"
  source_table = "u_imp_user"
  target_table = "sys_user"

  entries = {
    email = { target_field = "email", source_field = "u_email" }
    first = { target_field = "first_name", source_field = "u_first" }
    last  = { target_field = "last_name", source_field = "u_last" }
  }
}
```
</details>

<details>
<summary><strong>3 · Coalesce — match existing records (insert-vs-update key)</strong></summary>

```hcl
module "cmdb_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Imported CIs"
  source_table = "u_imp_ci"
  target_table = "cmdb_ci"

  entries = {
    serial = {
      target_field = "serial_number"
      source_field = "u_serial"
      coalesce     = true # find an existing CI by serial → UPDATE; otherwise INSERT
    }
    name = { target_field = "name", source_field = "u_name" }
  }
}
```
> ⚠️ With **no** coalesce field, every row **INSERTs** a new record. A coalesce field makes the map find an existing record to **UPDATE**. Getting this wrong duplicates or overwrites records — opt fields in deliberately.
</details>

<details>
<summary><strong>4 · Scripted source value (use_source_script)</strong></summary>

```hcl
module "scripted_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Computed Fields"
  source_table = "u_imp_data"
  target_table = "u_target"

  entries = {
    full_name = {
      target_field      = "u_full_name"
      use_source_script = true
      source_script     = <<-JS
 answer = (function transformEntry(source) {
 return source.u_first + ' ' + source.u_last;
 })(source);
 JS
    }
  }
}
```
When `use_source_script = true`, `source_field` is ignored and the value comes from `source_script`. ServiceNow seeds a default script body if you omit it. **Keep secrets and credentials out of script bodies** — they are stored in plain text in the instance and in Terraform state.
</details>

<details>
<summary><strong>5 · Reference-field mapping (referenced_value_field_name)</strong></summary>

```hcl
module "ref_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Incident with Caller"
  source_table = "u_imp_incident"
  target_table = "incident"

  entries = {
    caller = {
      target_field                = "caller_id" # a reference field on incident
      source_field                = "u_caller_email"
      referenced_value_field_name = "email" # match the referenced sys_user on its email column
    }
  }
}
```
</details>

<details>
<summary><strong>6 · Map-level transform script (onStart / transform)</strong></summary>

```hcl
module "scripted_transform" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Pre-processed Import"
  source_table = "u_imp_data"
  target_table = "u_target"

  script = <<-JS
 (function runTransformScript(source, map, log, target) {
 // custom onStart / transform logic — no secrets here (stored in plain text)
 })(source, map, log, target);
 JS

  entries = {
    name = { target_field = "u_name", source_field = "u_name" }
  }
}
```
Leave `script = null` (the default) to accept the ServiceNow-seeded default body.
</details>

<details>
<summary><strong>7 · Execution order + staged (inactive) map</strong></summary>

```hcl
module "second_pass" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Second Pass"
  source_table = "u_imp_shared"
  target_table = "u_target"

  order  = 200   # runs after lower-order maps on the same import set
  active = false # staged for review — will NOT process rows until set true

  entries = {
    name = { target_field = "u_name", source_field = "u_name" }
  }
}
```
</details>

<details>
<summary><strong>8 · Relaxing the mandatory-field default (opt-out)</strong></summary>

```hcl
module "lenient_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name                     = "Best-effort Import"
  source_table             = "u_imp_data"
  target_table             = "u_target"
  enforce_mandatory_fields = "warn" # log a warning but still process rows (default is "error")

  entries = {
    name = { target_field = "u_name", source_field = "u_name" }
  }
}
```
> ⚠️ Default is `"error"` — incomplete rows are **rejected**. Relax to `"warn"` or `"No"` only deliberately.
</details>

<details>
<summary><strong>9 · Opting into business rules + empty-field copy (cautious-automation opt-out)</strong></summary>

```hcl
module "full_automation_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name               = "Live Incident Sync"
  source_table       = "u_imp_incident"
  target_table       = "incident"
  run_business_rules = true # fire per-record business rules/workflows/notifications during transform
  copy_empty_fields  = true # blank target fields when the source value is empty

  entries = {
    number = { target_field = "number", source_field = "u_ref", coalesce = true }
  }
}
```
> ⚠️ Both default to the **safe** value. `run_business_rules = true` makes a bulk import fire server automation per row; `copy_empty_fields = true` can silently blank populated target data. Enable only when intended.
</details>

<details>
<summary><strong>10 · Per-entry scope override</strong></summary>

```hcl
module "mixed_scope_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Cross-scope Import"
  source_table = "u_imp_data"
  target_table = "u_target"
  scope        = module.application.sys_id # map-level scope; entries inherit it

  entries = {
    name = { target_field = "u_name", source_field = "u_name" }
    special = {
      target_field = "u_special"
      source_field = "u_special"
      scope        = module.other_application.sys_id # this entry overrides the map's scope
    }
  }
}
```
</details>

<details>
<summary><strong>11 · Protection policy on map and entries</strong></summary>

```hcl
module "protected_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name              = "Distributed Map"
  source_table      = "u_imp_data"
  target_table      = "u_target"
  protection_policy = "read" # read-only when downloaded/installed; null|""|"read"|"protected"

  entries = {
    name = {
      target_field      = "u_name"
      source_field      = "u_name"
      protection_policy = "protected"
    }
  }
}
```
</details>

<details>
<summary><strong>12 · for_each at scale — entries from a local map</strong></summary>

```hcl
locals {
  field_map = {
    short_description = "u_summary"
    description       = "u_detail"
    category          = "u_category"
    priority          = "u_prio"
    assignment_group  = "u_group"
  }
}

module "bulk_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Bulk Incident Map"
  source_table = "u_imp_incident"
  target_table = "incident"

  entries = {
    for target, src in local.field_map :
    target => { target_field = target, source_field = src }
  }
}
```
The map key is the Terraform map key only — keep it stable so adding/removing fields doesn't churn unrelated entries.
</details>

<details>
<summary><strong>13 · Integration with <code>terraform-servicenow-table</code> (target_table by name)</strong></summary>

```hcl
module "target_table" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-table?ref=v1.0.0"
  #... table definition...
}

module "import_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Custom Table Import"
  source_table = "u_imp_custom"
  target_table = module.target_table.name # consume the sibling table's name

  entries = {
    name = { target_field = "u_name", source_field = "u_name" }
  }
}
```
</details>

<details>
<summary><strong>14 · Integration with <code>terraform-servicenow-application</code> (scope by sys_id)</strong></summary>

```hcl
module "application" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-application?ref=v1.0.0"
  #... scoped application definition...
}

module "scoped_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "Scoped Import"
  source_table = "u_imp_data"
  target_table = "u_target"
  scope        = module.application.sys_id # consume the sibling application's sys_id
}
```
</details>

<details>
<summary><strong>15 · End-to-end composition — table + application + transform map</strong></summary>

```hcl
# Scoped application container
module "application" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-application?ref=v1.0.0"
  #... scoped application definition...
}

# Custom destination table
module "target_table" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-table?ref=v1.0.0"
  #... custom table + dictionary columns...
}

# Transform map wiring both siblings' outputs into this module's inputs
module "transform_map" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-transform-map?ref=v1.0.0"

  name         = "End-to-end Import"
  source_table = "u_imp_records"
  target_table = module.target_table.name  # sibling table name
  scope        = module.application.sys_id # sibling application sys_id

  enforce_mandatory_fields = "error" # data-integrity default (explicit for clarity)
  run_business_rules       = false   # cautious-automation default

  entries = {
    external_id = {
      target_field = "u_external_id"
      source_field = "u_ext_id"
      coalesce     = true # update existing records on the external id
    }
    name = { target_field = "u_name", source_field = "u_name" }
    notes = {
      target_field      = "u_notes"
      use_source_script = true
      source_script     = "answer = source.u_raw_notes.trim;"
    }
  }
}

output "transform_map_sys_id" {
  value = module.transform_map.sys_id
}

output "transform_entry_ids" {
  value = module.transform_map.entry_sys_ids
}
```
</details>

---

## 📥 Inputs

| Name | Type | Default | Required | Description |
|---|---|---|:---:|---|
| `name` | `string` | — | ✅ | Transform map name (`sys_transform_map`) — the record's natural key. Must be non-empty. |
| `source_table` | `string` | — | ✅ | Source (staging) table the map reads from. Must already exist on the instance. |
| `target_table` | `string` | — | ✅ | Target table the map writes records into. Must already exist (manage with `terraform-servicenow-table`). |
| `active` | `bool` | `true` | — | Whether the map is enabled. `false` stages it for review before processing rows. |
| `order` | `number` | `100` | — | Execution order when multiple maps target the same import set; lower runs first. |
| `copy_empty_fields` | `bool` | `false` | — | Copy empty source values to the target (overwriting with blank). Default `false` = safe. |
| `enforce_mandatory_fields` | `string` | `"error"` | — | `"No"` / `"warn"` / `"error"`. Default `"error"` rejects rows missing a mandatory target field. |
| `run_business_rules` | `bool` | `false` | — | Run business rules (and workflows/notifications/flows) on the target during transform. Default `false`. |
| `protection_policy` | `string` | `null` | — | Map file protection: `null` / `""` (none) / `"read"` / `"protected"`. |
| `script` | `string` | `null` | — | Optional onStart/transform script body. ServiceNow seeds a default when null. **No secrets.** |
| `scope` | `string` | `null` | — | Application scope (`sys_scope` sys_id) for the map. `null` defers to the integration user's context. |
| `entries` | `map(object({…}))` | `{}` | — | Field-mapping entries keyed by a stable caller-chosen string. Schema below. |

**`entries` object schema** (`map(object({...}))`):

| Field | Type | Default | Description |
|---|---|---|---|
| `target_field` | `string` | — (required) | Column on the **target** table to populate. Must be non-empty. |
| `source_field` | `optional(string)` | `null` | Column on the source/staging table to read (ignored when `use_source_script = true`). |
| `use_source_script` | `optional(bool)` | `false` | Compute the value from `source_script` instead of `source_field`. |
| `source_script` | `optional(string)` | `null` | Script body computing the value (only when `use_source_script = true`). ServiceNow seeds a default. |
| `coalesce` | `optional(bool)` | `false` | If `true`, match existing records on this field (**insert-vs-update key**) — see warning. |
| `referenced_value_field_name` | `optional(string)` | `null` | For reference fields: the column on the referenced table to match against. |
| `protection_policy` | `optional(string)` | `null` | `null` / `""` / `"read"` / `"protected"`. |
| `scope` | `optional(string)` | `null` | Per-entry scope override; defaults to the map's `scope`. |

> ⚠️ **`coalesce` controls insert-vs-update.** A coalesce field finds an existing target record to **UPDATE**; with no coalesce field, every row **INSERTs**. Getting this wrong duplicates or overwrites records. Defaults to `false` on every entry — opt in deliberately.
>
> 🧱 **Validation rules enforced:** `name`/`source_table`/`target_table` non-empty; `enforce_mandatory_fields` ∈ `{No, warn, error}`; `protection_policy` (map and per-entry) ∈ `{null, "", read, protected}`; every entry has a non-empty `target_field`; every entry sets `source_field` **or** `use_source_script = true`.
>

---

## 🧾 Outputs

| Output | Contents | Notes |
|---|---|---|
| `sys_id` | sys_id of the transform map (`sys_transform_map`) | **Primary output.** Instance-specific; the value `terraform import` adopts. |
| `name` | Transform map name | — |
| `source_table` | Source (staging) table the map reads from | — |
| `target_table` | Target table the map writes into | — |
| `entry_sys_ids` | Map of entry key → `sys_id` (`sys_transform_entry`) | Empty `{}` when no entries are defined. |
| `entry_target_fields` | Map of entry key → `target_field` | Audit of what each mapping populates. |

> ℹ️ No outputs are `sensitive`. `entry_sys_ids` / `entry_target_fields` are empty maps (not `null`) when `entries = {}`.

---

## 🧠 Architecture Notes

- 🆔 **`sys_id` is instance-specific.** A map imported on **dev** has a different 32-char `sys_id` on **test**/**prod**. Never hardcode a `sys_id` across instances — wire it through module outputs, and use `terraform import` per instance to adopt existing records.
- 🔗 **Record ordering is implicit.** Each entry sets `map = servicenow_transform_map.this.id`, so Terraform creates the **map before any entry** automatically — no `depends_on` needed.
- 🧩 **No nested blocks, no `dynamic`.** Both `servicenow_transform_map` and `servicenow_transform_entry` are flat attribute records. Entries are a `for_each` map keyed by a stable string — never `count` — so adding/removing one entry doesn't reindex the others.
- 🎯 **Scope inheritance.** Each entry inherits the map's `scope` via `try(each.value.scope, var.scope)` unless it sets its own. `null` scope defers to the integration user's current application context — document the resulting scope if you leave it null.
- 🔐 **Basic-auth provider.** The provider authenticates with HTTP basic auth configured by the caller (`SERVICENOW_*`). The module declares only the provider requirement; it never handles credentials.
- 🌱 **Computed-seeded fields.** `protection_policy` and `script` are pass-through when set and otherwise left for ServiceNow to seed (no protection / default transform script body) — leave them `null` to accept instance defaults.

**Importing an existing map on a given instance:**

```bash
terraform import servicenow_transform_map.this <sys_id>
# entries are imported individually, keyed by your entries map key:
terraform import 'servicenow_transform_entry.this["short_desc"]' <entry_sys_id>
```

---

## 🧱 Design Principles

| Secure / safe default | Enforced by | Opt-out |
|---|---|---|
| **Reject incomplete rows** | `enforce_mandatory_fields = "error"` | Set `"warn"` or `"No"` |
| **Never blank populated target fields** | `copy_empty_fields = false` | Set `copy_empty_fields = true` |
| **No per-record automation on bulk import** | `run_business_rules = false` | Set `run_business_rules = true` |
| **No implicit duplicate/overwrite** | every entry `coalesce = false` | Set `coalesce = true` on the match field |
| **Scoped, never silently Global** | explicit `scope` variable (+ per-entry override) | Leave `scope = null` (defers to integration user's context — document it) |
| **Secrets out of band** | `script` / `source_script` documented as plain-text-stored | n/a — never put secrets in script bodies |

Other principles: one keystone named `this`; child entries via `for_each` over `map(object({...}))`; deeply-typed `object` schema with `optional` defaults; `validation {}` blocks on every closed value set; `sys_id`-first outputs.

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check

# plan / apply require SERVICENOW_* credentials for a (sub-prod) instance:
export SERVICENOW_INSTANCE_URL="https://devXXXXX.service-now.com"
export SERVICENOW_USERNAME="svc_terraform"
export SERVICENOW_PASSWORD="••••••" # from secret store, never in the repo
terraform plan
terraform apply
terraform output sys_id
```

> ⚠️ Pin the module with `?ref=v1.0.0` — **never a branch**. CI runs **plan-only**; a human reviews and applies.

---

## 🧪 Testing

- `terraform init -backend=false && terraform validate` — schema and type checks (no credentials needed).
- `terraform fmt -check` — formatting gate.
- `terraform plan` against a **sub-production** instance — confirm the map and entries appear, the keystone `sys_id` populates, and `entry_sys_ids` lists every entry key.
- Verify a small import-set run on dev before promoting: confirm `coalesce` updates the right records and mandatory-field enforcement behaves as configured.

---

## 💬 Example Output

```text
Apply complete! Resources: 4 added, 0 changed, 0 destroyed.

Outputs:

sys_id = "a1b2c3d4e5f60718293a4b5c6d7e8f90"
name = "Imported Incidents"
source_table = "u_imp_incident"
target_table = "incident"
entry_sys_ids = {
 "number" = "11aa22bb33cc44dd55ee66ff77001122"
 "short_desc" = "99887766554433221100ffeeddccbbaa"
}
entry_target_fields = {
 "number" = "number"
 "short_desc" = "short_description"
}
```

---

## 🔍 Troubleshooting

| Symptom | Likely cause | Resolution |
|---|---|---|
| **401 / credential-chain failure** | `SERVICENOW_*` env vars unset or pointing at the wrong instance | Export `SERVICENOW_INSTANCE_URL` / `SERVICENOW_USERNAME` / `SERVICENOW_PASSWORD` for a sub-prod instance from your secret store; confirm the integration user is active. |
| **403 on create/update** | Integration user lacks `admin` / `import_admin` | Grant the least-privilege role (`import_admin` where it suffices) — see Required ServiceNow Roles. |
| **Records land in Global scope** | `scope` left `null` and the user's session scope is Global | Pass an explicit `scope` sys_id (e.g. `module.application.sys_id`). |
| **"Source table / target table not found"** | Staging or target table doesn't exist yet | Create the target with `terraform-servicenow-table` and the import-set staging table first; the map references both by name. |
| **Plan fails: "must set source_field or use_source_script"** | An entry has neither `source_field` nor `use_source_script = true` | Set one — a mapping needs a source value or a script to compute one. |
| **Imported rows duplicated** | No `coalesce` field defined | Set `coalesce = true` on the field that uniquely identifies an existing record. |
| **Imported rows overwrote unrelated records** | Wrong field marked `coalesce` | Coalesce only the true business key; remove `coalesce` from non-unique fields. |
| **`sys_id` mismatch after import** | `sys_id` is **instance-specific**; you used a dev sys_id on test/prod | Re-run `terraform import servicenow_transform_map.this <sys_id>` with the sys_id from the *target* instance. |
| **Unexpected automation fired on import** | `run_business_rules = true` | Set it back to `false` unless per-record automation is intended for imports. |

---

## 🔗 Related Docs

- Terraform Registry — `tylerhatton/servicenow` provider (`servicenow_transform_map`, `servicenow_transform_entry`)
- ServiceNow Product Docs — Import Sets and Transform Maps
- ServiceNow Product Docs — Field Maps and Coalescing
- ServiceNow Product Docs — Transform Scripts (onStart / onBefore / onAfter)
- sibling modules — `terraform-servicenow-table` (target table), `terraform-servicenow-application` (scope)

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
