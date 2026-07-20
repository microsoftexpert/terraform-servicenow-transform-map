###############################################################################
# tf_mod_servicenow_transform_map — variables
#
# Keystone: servicenow_transform_map (sys_transform_map) — named "this"
# Children: servicenow_transform_entry (sys_transform_entry) — for_each map
#
# Variable order (house standard): primary identity, required args, optional
# configuration, then the child collection last.
###############################################################################

# ─────────────────────────────── Primary identity ──────────────────────────

variable "name" {
 description = <<-EOT
 Name of the transform map (sys_transform_map). This is the record's natural
 key and the human-readable label shown in the Transform Maps list.
 EOT
 type = string

 validation {
 condition = length(trimspace(var.name)) > 0
 error_message = "name must be a non-empty string."
 }
}

# ─────────────────────────────── Required arguments ────────────────────────

variable "source_table" {
 description = <<-EOT
 Source table the transform map reads from — typically an import-set staging
 table (e.g. "u_imp_my_data"). The staging table must already exist on the
 instance before the map can be applied.
 EOT
 type = string

 validation {
 condition = length(trimspace(var.source_table)) > 0
 error_message = "source_table must be a non-empty string."
 }
}

variable "target_table" {
 description = <<-EOT
 Target table the transform map writes records into (e.g. "incident",
 "cmdb_ci", or a custom "u_*" table). The target table must already exist
 (manage it with tf_mod_servicenow_table) before this map is applied.
 EOT
 type = string

 validation {
 condition = length(trimspace(var.target_table)) > 0
 error_message = "target_table must be a non-empty string."
 }
}

# ─────────────────────────────── Optional configuration ────────────────────

variable "active" {
 description = <<-EOT
 Whether the transform map is enabled. Defaults to true so a newly-applied
 map is live. Set to false to stage a map for review before it processes
 import-set rows.
 EOT
 type = bool
 default = true
}

variable "order" {
 description = <<-EOT
 Execution order when multiple transform maps target the same import set.
 Lower numbers run first. Defaults to 100.
 EOT
 type = number
 default = 100
}

variable "copy_empty_fields" {
 description = <<-EOT
 If true, copy empty source values to the target record (overwriting any
 existing target value with a blank). Defaults to false — the safe choice:
 empty source columns leave existing target data untouched, avoiding silent
 blanking of populated fields during an import.
 EOT
 type = bool
 default = false
}

variable "enforce_mandatory_fields" {
 description = <<-EOT
 Mandatory-field enforcement during transformation. One of:
 "No" — do not enforce; rows with missing mandatory fields are inserted
 "warn" — log a warning but still process the row
 "error" — reject rows missing a mandatory target field
 Defaults to "error" (data-integrity default): incomplete rows are rejected
 rather than silently written. Relax to "warn"/"No" only deliberately.
 EOT
 type = string
 default = "error"

 validation {
 condition = contains(["No", "warn", "error"], var.enforce_mandatory_fields)
 error_message = "enforce_mandatory_fields must be one of: No, warn, error."
 }
}

variable "run_business_rules" {
 description = <<-EOT
 If true, run business rules (and the engines layered on them — workflows,
 notifications, flows) on the target table during transformation. Defaults
 to false (cautious-automation default): a bulk import will NOT fire
 per-record server automation unless you explicitly opt in. Set true only
 when the target table's business rules are intended to run for imported
 rows.
 EOT
 type = bool
 default = false
}

variable "protection_policy" {
 description = <<-EOT
 How this map's application files are protected when downloaded or installed:
 null / "" — no protection (default)
 "read" — read-only protection
 "protected" — fully protected
 Computed-seeded by ServiceNow when omitted; leave null to accept the
 instance default.
 EOT
 type = string
 default = null

 validation {
 condition = var.protection_policy == null || contains(["", "read", "protected"], var.protection_policy)
 error_message = "protection_policy must be null or one of: \"\" (none), read, protected."
 }
}

variable "script" {
 description = <<-EOT
 Optional onStart/transform script body executed during transformation.
 ServiceNow seeds a default function body when omitted, so leave null unless
 you need custom transform logic. Keep secrets and credentials OUT of this
 script — script bodies are stored in plain text in the instance and in
 Terraform state.
 EOT
 type = string
 default = null
}

variable "scope" {
 description = <<-EOT
 Application scope (sys_scope sys_id) the transform map and its entries
 belong to. Pass the sys_id of a scoped application (e.g.
 module.application.sys_id) so records do NOT silently land in the Global
 scope. Leaving this null defers to the integration user's current
 application context — document the resulting scope if you do.

 Each entry inherits this scope unless it sets its own `scope`.
 EOT
 type = string
 default = null
}

# ─────────────────────────────── Child collection (entries) ────────────────

variable "entries" {
 description = <<-EOT
 Field-mapping entries (sys_transform_entry), keyed by a stable caller-chosen
 string (used only as the Terraform map key). Each entry maps one target
 field. The parent map sys_id is wired automatically — do not supply it.

 map(object({
 target_field = string # REQUIRED — column on the target table to populate
 source_field = optional(string, null) # column on the source/staging table to read (ignored when use_source_script = true)
 use_source_script = optional(bool, false) # if true, compute the value from source_script instead of source_field
 source_script = optional(string, null) # script body computing the value (only when use_source_script = true); ServiceNow seeds a default when omitted
 coalesce = optional(bool, false) # if true, match existing records on this field (insert-vs-update key) — see WARNING below
 referenced_value_field_name = optional(string, null) # for reference fields: the column on the referenced table to match against
 protection_policy = optional(string, null) # null/""|"read"|"protected"
 scope = optional(string, null) # per-entry scope override; defaults to the map's `scope`
 }))

 WARNING — `coalesce` controls insert-vs-update. A coalesce field is used to
 find an existing target record to UPDATE; with no coalesce field every row
 INSERTS a new record. Getting this wrong duplicates or overwrites records.
 Defaults to false on every entry — opt a field in deliberately.
 EOT
 type = map(object({
 target_field = string
 source_field = optional(string, null)
 use_source_script = optional(bool, false)
 source_script = optional(string, null)
 coalesce = optional(bool, false)
 referenced_value_field_name = optional(string, null)
 protection_policy = optional(string, null)
 scope = optional(string, null)
 }))
 default = {}

 validation {
 condition = alltrue([
 for e in values(var.entries):
 length(trimspace(e.target_field)) > 0
 ])
 error_message = "Every entry must set a non-empty target_field."
 }

 validation {
 condition = alltrue([
 for e in values(var.entries):
 e.protection_policy == null || contains(["", "read", "protected"], e.protection_policy)
 ])
 error_message = "Each entry.protection_policy must be null or one of: \"\" (none), read, protected."
 }

 validation {
 condition = alltrue([
 for e in values(var.entries):
 e.use_source_script || e.source_field != null
 ])
 error_message = "Each entry must set source_field, or set use_source_script = true to compute the value from a script."
 }
}
