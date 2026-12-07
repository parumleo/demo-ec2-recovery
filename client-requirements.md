# Recovery change request — application server and business data

The application was restored during a controlled recovery exercise. Users can
reach the recovered server, but the next infrastructure run proposes changes to
compute and storage despite the environment being operational.

## Required outcome
- The **recovered EC2 instance ID must not change** during the Terraform repair.
- The existing **8 GiB EBS business-data volume ID must not change** and its
  attachment must not be detached or recreated during the repair.
- Preserve the existing security-group and instance-profile identities.
- No application interruption or data loss is permitted in the repair phase.
- Reject any plan that creates an extra EC2 instance, deletes a protected
  resource, or detaches/replaces the data-volume attachment.
- Record the plan actions and verify the actual AWS attachment after the fix.

This is a **disposable training environment**. Recovery simulation itself is a
separate preparation step with a planned cutover, not a zero-downtime production DR
procedure. Do not share cloud credentials or Terraform state snapshots.
