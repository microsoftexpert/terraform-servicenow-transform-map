###############################################################################
# tf_mod_servicenow_transform_map — main
#
# A thin, total renderer of the typed inputs onto provider records:
# - servicenow_transform_map.this — the keystone (sys_transform_map)
# - servicenow_transform_entry.this — field mappings (sys_transform_entry),
# one per entry, wired to the map sys_id
#
# Both resources are flat attribute records (no nested blocks), so there are no
# dynamic blocks. Entries reference the map by sys_id, which makes Terraform
# create the map before any entry implicitly.
###############################################################################

# ─────────────────────────────── Keystone: transform map ───────────────────

resource "servicenow_transform_map" "this" {
 name = var.name
 source_table = var.source_table
 target_table = var.target_table

 active = var.active
 order = var.order
 copy_empty_fields = var.copy_empty_fields
 enforce_mandatory_fields = var.enforce_mandatory_fields
 run_business_rules = var.run_business_rules

 # Optional + computed: pass-through when set, otherwise let ServiceNow seed
 # its default (no protection / default transform script body).
 protection_policy = var.protection_policy
 script = var.script

 # Explicit application scope — never silently Global. null defers to the
 # integration user's current application context.
 scope = var.scope
}

# ─────────────────────────────── Children: transform entries ───────────────

resource "servicenow_transform_entry" "this" {
 for_each = var.entries

 # Implicit dependency on the keystone: the map sys_id orders creation.
 map = servicenow_transform_map.this.id
 target_field = each.value.target_field

 source_field = try(each.value.source_field, null)
 use_source_script = try(each.value.use_source_script, false)
 source_script = try(each.value.source_script, null)

 # coalesce drives insert-vs-update — defaults false on every entry.
 coalesce = try(each.value.coalesce, false)
 referenced_value_field_name = try(each.value.referenced_value_field_name, null)

 protection_policy = try(each.value.protection_policy, null)

 # Each entry inherits the map's scope unless it overrides it.
 scope = try(each.value.scope, var.scope)
}
