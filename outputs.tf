###############################################################################
# tf_mod_servicenow_transform_map — outputs
#
# Primary output is `sys_id` (the keystone's 32-char sys_id) — the
# cross-resource reference type and the value `terraform import` adopts.
# `sys_id` is INSTANCE-SPECIFIC: a map imported on dev has a different sys_id
# on test/prod.
###############################################################################

output "sys_id" {
 description = "sys_id of the transform map (sys_transform_map). Instance-specific."
 value = servicenow_transform_map.this.id
}

output "name" {
 description = "Name of the transform map."
 value = servicenow_transform_map.this.name
}

output "source_table" {
 description = "Source (staging) table the transform map reads from."
 value = servicenow_transform_map.this.source_table
}

output "target_table" {
 description = "Target table the transform map writes records into."
 value = servicenow_transform_map.this.target_table
}

output "entry_sys_ids" {
 description = "Map of entry key -> sys_id (sys_transform_entry). Empty when no entries are defined."
 value = { for k, e in servicenow_transform_entry.this: k => e.id }
}

output "entry_target_fields" {
 description = "Map of entry key -> target_field, for auditing what each mapping populates."
 value = { for k, e in servicenow_transform_entry.this: k => e.target_field }
}
