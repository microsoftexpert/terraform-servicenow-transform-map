# SCOPE — terraform-servicenow-transform-map

## Design intent
Manages an import transform map (sys_transform_map) and its field entries (sys_transform_entry) — the mapping that moves import-set rows into a target table. Entries reference the map by sys_id and map source columns to target fields.

## In scope
- **`servicenow_transform_map.this`** — the transform map (sys_transform_map); the keystone, named `this`.
- `servicenow_transform_entry` — field mapping entries (sys_transform_entry) — `for_each` map; reference the map.

## Out of scope / consumed by name
- The target table (terraform-servicenow-table; consumed by name).
- The import-set staging (source) table (terraform-servicenow-table when custom-built, otherwise any existing staging table; consumed by name) — and the data load itself.

## Consumes
| Input | Type | Source module |
|---|---|---|
| `source_table` | string | terraform-servicenow-table.name — the import-set staging table this map reads from |
| `target_table` | string | terraform-servicenow-table.name — the destination table for the transform |
| `scope` | string | terraform-servicenow-application — the scope the map belongs to |

## Required ServiceNow roles
| Role | Required for | Notes |
|---|---|---|
| `admin` | Create/manage transform maps and entries | Table-level configuration. |
| `import_admin` | Manage import/transform configuration | Narrower role for import set / transform administration. |

## ServiceNow Prerequisites
- Target table must exist (terraform-servicenow-table).
- An import-set (staging) table for the source data.
- Target application scope decided.

## Emits
| Output | Description | Consumed by |
|---|---|---|
| `sys_id` | sys_id of the transform map (instance-specific) — **primary output** | Imports, references |
| `name` | Transform map name | References |
| `source_table` | Source (staging) table the map reads from | Audit |
| `target_table` | Target table the map writes into | Audit |
| `entry_sys_ids` | Map of entry key -> sys_id | Audit, imports |
| `entry_target_fields` | Map of entry key -> target_field | Audit of what each mapping populates |

## Provider gotchas
- Entries reference the map by sys_id — the map is created before its entries (implicit ordering).
- A coalesce field on an entry controls insert-vs-update — getting it wrong duplicates or overwrites records.
- `sys_id` is instance-specific.

## Design decisions
- Map + entries are one module (a map is useless without its field mappings).
- Entries are a `for_each` map keyed by stable names.

---
> Module type: **composite** (2 resources). Provider: `tylerhatton/servicenow` = 0.11.0. Keystone backing table: `sys_transform_map`. Authored against the live v0.11.0 schema; `sys_id` is instance-specific.
