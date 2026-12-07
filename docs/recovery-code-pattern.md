# Diagnostic code patterns (do not apply before investigation)

The recording guide shows these choices only after reviewing the initial HCP
Terraform plan, the EC2 identities, and the EBS attachment. Do not copy these
snippets straight into the baseline before recording.

## Approach A: Reconcile a replaced EC2 under a new address

In the recovered configuration, replace the obsolete original EC2 declaration
with a declaration that represents the **existing** recovered server, and
change the volume attachment instance reference accordingly. Preserve the
existing volume's resource address and its identity.

Example tracked state-transition blocks (Terraform 1.7+):

```hcl
variable "recovered_instance_id" {
  type = string
}

variable "data_volume_id" {
  type = string
}

removed {
  from = aws_instance.app
  lifecycle { destroy = false }
}

removed {
  from = aws_volume_attachment.data
  lifecycle { destroy = false }
}

import {
  to = aws_instance.recovered
  id = var.recovered_instance_id
}

import {
  to = aws_volume_attachment.recovered
  id = format("/dev/sdf:%s:%s", var.data_volume_id, var.recovered_instance_id)
}
```

Resource declarations **must also be edited**, with names/arguments matching
actual existing infrastructure. Never have an old and new resource block for
the same real EC2 or attachment. In the HCP workspace, add `recovered_instance_id`
and `data_volume_id` as **Terraform variables**, not environment variables,
or use `TF_VAR_...` environment variables. The exact names can be chosen in
source code after inspecting the existing resource configuration.

The initial plan with these blocks may include benign tag updates. **Do not
apply** if it includes `create`, `delete`, `replace` for the recovered EC2,
volume or attachment, or if it would detach the data volume. `removed` with
`destroy = false` changes state ownership and leaves AWS resources alone.

## Approach B: Retain the original logical resource address

An alternative is to reconcile the old address and import the replacement
at that same address. This normally requires a carefully sequenced state
operation rather than a single HCP VCS-driven plan. Do not run `terraform
state rm` against a shared/production workspace without a remote state
backup and an explicit review. In this task the code-based approach is
usually easier to audit in the HCP runs page, but it is not selected before
the investigation.

## EBS caution

- Data EBS volume remains under `aws_ebs_volume.data`.
- An EBS attachment is a separate Terraform resource with its own instance ID.
- An `aws_ebs_volume_attachment` import ID is
  `DEVICE_NAME:VOLUME_ID:INSTANCE_ID`.
- Do not use `force_detach = true` or rely on `skip_destroy = true` as a
  shortcut to make a dangerous plan look acceptable.
- Keep imported EC2 configuration consistent with the actual AMI, instance
  type, network, tags, and instance profile. After the first import plan,
  examine any proposed drift before approving.
