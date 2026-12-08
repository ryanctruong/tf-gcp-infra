# tf-gcp-infra

Terraform manages GCP infrastructure for Ghostbuster and the personal website.
Both application modules share root state in
`gs://rt-pweb-prod-tfstate-bucket/terraform/rt-pweb-prod/`.

## Making an infrastructure change

1. Create a branch and edit the relevant Terraform files. Service account grants
   live in `ghostbuster/iam.tf` and `personal_website/iam.tf`.
2. Open a pull request against `main`.
3. Wait for **Terraform checks** and **Terraform plan**. Open the workflow run's
   **Plan** step to review the proposed changes before merging.
4. Merge the PR. Actions generates a fresh plan from the merged commit and
   applies that saved plan automatically. There is no deployment approval step.
5. Verify **Terraform apply** succeeded in the Actions tab. A merged PR does not
   itself mean deployment succeeded; resolve failures before merging more changes.

Plan and apply jobs share a concurrency group and use GCS state locking.
Running applies are never cancelled by newer merges. Pending runs may be
superseded; every apply handles the complete configuration on `main`. Runs
already superseded before deployment skip applying older code.

PR plans are previews: the post-merge plan can differ if infrastructure or state
has changed. Application repositories continue to deploy Cloud Run images,
revisions, and traffic; Terraform ignores those release-owned fields.

Fork and Dependabot PRs run formatting and validation without GCP access; their
cloud plan is skipped. For a cloud plan of a reviewed external change, place it
on a trusted branch in this repo. Only run trusted Terraform code with cloud
credentials. Logs and plans are public; the spreadsheet ID is marked sensitive,
and saved binary plans are not uploaded as artifacts.

## Authentication and configuration

GitHub OIDC / GCP Workload Identity Federation supplies short-lived credentials,
without a service account key:

- `terraform-plan@rt-pweb-prod.iam.gserviceaccount.com` reads managed resources
  and app state. It can create/delete the app state lock but cannot write app state.
- `terraform-apply@rt-pweb-prod.iam.gserviceaccount.com` manages the resource types
  in this repo and writes app state. It trusts only pushes to `main`.
- Both can list state object names. Neither has a direct grant to read the
  separate bootstrap state. The apply identity manages IAM and is privileged.

The workflow sets project `rt-pweb-prod` and region `us-central1`.
`GHOSTBUSTER_SPREADSHEET_ID` is a repository Actions secret, passed through
`TF_VAR_ghostbuster_spreadsheet_id`. Local `.tfvars` remain ignored by Git.

## Administrator bootstrap

`bootstrap/github-actions` manages CI identities, the OIDC provider, custom
roles, and state access in the separate GCS prefix `bootstrap/github-actions`.
CI validates it but **does not automatically apply it**. An administrator
manages CI authentication changes separately:

```sh
terraform -chdir=bootstrap/github-actions init
terraform -chdir=bootstrap/github-actions plan -out=bootstrap.tfplan
terraform -chdir=bootstrap/github-actions apply bootstrap.tfplan
```

New resource types may need permissions added to the bootstrap custom roles
before CI can manage them. Managing secret IAM does not need secret payload access.

## Local checks

Use Terraform 1.17.3 (the CI version) and Application Default Credentials for
cloud plans. Run from the repository root:

```sh
terraform fmt -check -recursive
terraform init
terraform validate
terraform plan
```

Use Actions for routine applies so deployed configuration is tracked on `main`.
Protect `main` with PRs and required **Terraform checks** and **Terraform plan**
checks; no approving review is required for a solo maintainer.
