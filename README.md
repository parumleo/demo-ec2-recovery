# EC2 + EBS recovery investigation starter

Existing **HCP Terraform VCS workspace** manages an EC2 and a separately
managed persistent EBS data volume. During an authorized, controlled DR drill,
a replacement instance is launched outside Terraform and the volume is
reattached. A later HCP plan reports surprising EC2/attachment actions.

**You must deploy the baseline through HCP Terraform first.** The ZIP cannot
contain a real Terraform state or already deployed EC2 resources. Do not
assert that the DR condition exists until preparation has been tested.

## Files
- `versions.tf`, `main.tf`, `variables.tf`, `outputs.tf`: baseline Terraform.
- `cloud.tf.example`: template for linking CLI to your specific HCP organization
  and VCS workspace; copy to `cloud.tf` and replace placeholders, or remove
  if your VCS workspace does not need the CLI integration.
- `client-requirements.md`: client-facing constraints.
- `scripts/prepare_recovery.sh`: **outside-Terraform, disruptive lab-only** DR exercise.
- `scripts/terminate_old_for_fixture.sh`: OPTIONAL controlled original EC2 termination.
- `scripts/inspect_recovery.sh`: evidence/identity checks.

## Before recording
1. Use a dedicated disposable AWS account and a **new, empty HCP workspace**,
   connected to a **private GitHub repository**, with AWS credentials configured
   **in HCP** (OIDC preferred). Keep Auto Apply OFF.
2. Verify account/region, default VPC/subnet, permissions for EC2, EBS, IAM,
   SSM, and expected billing. Configure HCP `TF_VAR_aws_region` if needed.
3. Push the baseline files, review the first HCP plan, **Confirm & Apply**.
4. Record HCP Outputs: original instance ID and data volume ID.
5. From your authorized local AWS CLI, set the corresponding environment variables
   and invoke `scripts/prepare_recovery.sh`. The old instance is stopped; the
   data volume is moved to the recovered instance; the old is left stopped.
6. If required for a clear recreation proposal, **only in this disposable lab**,
   run `scripts/terminate_old_for_fixture.sh` after checking recovery. This is
   destructive and is not part of the recorded repair.
7. Verify the new EC2 and volume attachment in the AWS Console; check the
   recovered workload's actual health separately. Queue a fresh HCP plan.
   It should expose the mismatch between state and AWS without any new source
   commit. Do NOT apply it. Begin the recording there.

### IMPORTANT: data integrity
The lab EBS data volume is empty unless you put a sentinel/test file on it.
To demonstrate **data preservation** in the recording, initialize the volume,
write a harmless test file, and record its SHA-256 **before the DR cutover**.
After attachment to the recovered instance, verify the same file/hash from
inside the recovered instance. EC2 Nitro devices often appear as NVMe devices
regardless of the `/dev/sdf` mapping name; identify by EBS volume serial,
not an assumed Linux device path. Do not format an existing populated volume.
A volume ID check alone does **not** prove file integrity.

### HCP and import gotcha
Use Terraform configuration `removed` and `import` blocks, committed to Git,
for state transitions reviewed in the HCP plan/apply UI. **Do not depend on
running `terraform import` directly in the HCP web console**: the CLI import
command is not remotely executed there. Any `removed`/`import` change should be
reviewed with a remote state backup and zero destructive actions before apply.

### Cost and cleanup
Real EC2, EBS, and other resources cost money. After the recording, perform
an explicitly approved cleanup; a `prevent_destroy` guard intentionally blocks
unreviewed destruction. The remote state may contain sensitive data—do not
include it in submissions. Never run destructive scripts in a production account.
