# GCP infrastructure

Terraform infrastructure for the personal website, Ghostbuster, and Control Tower
in `rt-pweb-prod` (`us-central1`). Application state uses the existing GCS backend;
CI identities and custom roles have a separate administrator-managed state under
`bootstrap/github-actions`.

Pull requests run checks and a plan. Merging to `main` automatically plans and
applies the merged configuration. Review the plan before merging.

## Ghostbuster environment consistency

`EMAIL_BLOCKLIST` is declared in Terraform through the sensitive
`ghostbuster_email_blocklist` input. This checkout supplies its existing value
from ignored `ghostbuster.access.auto.tfvars`. Configure a repository secret or
variable named `GHOSTBUSTER_EMAIL_BLOCKLIST` in `tf-gcp-infra` with the same value
as the application's `EMAIL_BLOCKLIST` repository variable. Keep both values in
sync while both deployment paths manage the environment. Missing/empty inputs
fail validation rather than clearing the live blocklist. Sensitive inputs are
redacted in normal plan output but remain in Terraform state.

## Control Tower

`control_tower/` follows the existing application module layout, with runtime
accounts in `service_accounts.tf`, permissions in `iam.tf`, and services in
`cloud_run.tf`. `foundation.tf` contains the new repository, secret metadata,
API enablement, IAP service identity, and shared-pool provider configuration.

It creates:

- `control-tower-client`, `control-tower-api`, and `control-tower-deployer` service accounts.
- `control-tower-images` Artifact Registry Docker repository.
- `control-tower-database-url` Secret Manager metadata (no secret value in Terraform).
- A `control-tower` provider in the existing `github-actions` Workload Identity
  pool, following the website/Ghostbuster deployment arrangement. It trusts
  numeric repository ID `1480137338`, owner ID `353524967`
  (`ryanctruong/control-tower`), only on `main` for pushes and manual workflows.
  Pull requests cannot deploy. The existing providers are unchanged.
- API access to the database secret, read-only access to existing `billing_export`
  and `inference_logs` BigQuery datasets, BigQuery job creation, and Cloud Run
  service metadata for the health panel. The client has no database/data access.
- Optional Cloud Run services: an IAP-protected client and an IAM-protected API.
  Only the frontend runtime and deployment smoke-test identity receive API
  invocation grants. IAP invokes the client; accounts supplied through `control_tower_iap_members`
  receive dashboard access. No public principals are added.

Both services scale from zero to three instances with 1 CPU and 512 MiB memory.
API ingress accepts internet routing but requires a valid Google service-account
ID token and IAM permission; it is not anonymously accessible. No load balancer
or VPC is required for this arrangement. Google manages HTTPS on the run.app URLs.
The database URL must itself enforce a read-only database role: Secret Manager
permissions do not make an owner database connection read-only.

### Stage 0: update Terraform CI privileges

The existing custom Terraform roles did not cover repository/secret creation,
API enablement, BigQuery dataset IAM, or IAP policies. Review and apply the changes
in `bootstrap/github-actions` using an administrator identity before the app
configuration is applied by CI. The bootstrap state is not applied by the root
workflow. Its WIF viewer/admin grants let the Terraform identities manage the
new provider within the existing shared pool; the app GitHub deployer does not
receive them. Neither plan nor apply gets permission to
read database secret values through these additions.

```sh
terraform -chdir=bootstrap/github-actions init -lockfile=readonly
terraform -chdir=bootstrap/github-actions plan -var='project_id=rt-pweb-prod' -var='region=us-central1'
# Review the plan before applying the bootstrap state.
```

### Configure dashboard access

Set `control_tower_iap_members` in an ignored `.auto.tfvars` file. This checkout
uses `control_tower.access.auto.tfvars`; it contains the real account locally.
Use explicit `user:email` or `group:email` principals. For example:

```hcl
control_tower_iap_members = ["user:dashboard-owner@example.com"]
```

For GitHub Actions, add a repository secret (preferred) or variable named
`CONTROL_TOWER_IAP_MEMBERS`, containing the JSON array of approved principals.
The workflow passes it as `TF_VAR_control_tower_iap_members`. If omitted, the
empty list fails module validation, so CI cannot silently proceed without an
explicit access list. Account addresses are kept out of shared configuration;
they still appear in Terraform state and IAM policies.

### Stage 1: foundation

`control_tower_deploy_services` defaults to `false`. The initial root plan creates
the identities, APIs, repository, secret metadata, and permissions without
attempting to start containers whose images or secret values don't exist yet.
The other application modules are unchanged.

The foundation uses these deployment values:

- Image repository: `us-central1-docker.pkg.dev/rt-pweb-prod/control-tower-images`.
- Deployment account: `control-tower-deployer@rt-pweb-prod.iam.gserviceaccount.com`.
- GitHub provider: `projects/88743041703/locations/global/workloadIdentityPools/github-actions/providers/control-tower`.

Service URLs are available in the Cloud Run console after service creation.

Populate the dedicated database secret with a newly provisioned read-only Neon
connection string using Secret Manager's UI or another secure secret input.
Do not commit the URL, put it in tfvars, or paste it into a shell command.
The services reference enabled secret version `1` by default. If the version
changes, set `database_secret_version` in the module call accordingly.

Publish both real application images to the repository above. Cloud Run needs
Linux amd64 images; on Apple Silicon build with `--platform linux/amd64`, then
push using an authorized identity. Expected image paths are:

```text
us-central1-docker.pkg.dev/rt-pweb-prod/control-tower-images/client:INITIAL_TAG
us-central1-docker.pkg.dev/rt-pweb-prod/control-tower-images/api:INITIAL_TAG
```

### Stage 2: services and browser access

For local planning, set these non-secret inputs in an ignored `.auto.tfvars`
file (or pass them explicitly):

```hcl
control_tower_deploy_services = true
control_tower_client_image = "us-central1-docker.pkg.dev/rt-pweb-prod/control-tower-images/client:INITIAL_TAG"
control_tower_api_image = "us-central1-docker.pkg.dev/rt-pweb-prod/control-tower-images/api:INITIAL_TAG"
```

For the root GitHub Actions workflow, configure repository variables:

| Variable | Value |
| --- | --- |
| `CONTROL_TOWER_DEPLOY_SERVICES` | `true` after prerequisites are ready |
| `CONTROL_TOWER_CLIENT_IMAGE` | Initial published client image URI |
| `CONTROL_TOWER_API_IMAGE` | Initial published API image URI |

Keep the enable flag set after creation. Setting it back to false requests
service removal and is deliberately blocked by `prevent_destroy`. The two
images must be provided before services can be enabled. Terraform establishes
initial images; subsequent application workflows own image releases, revisions,
and traffic, matching the existing website convention. Those application
workflows are a separate step; this repo only provisions their permissions.

For Gmail accounts or accounts outside a Google organization, configure IAP's external consent screen
and custom OAuth client as a one-time administrator step. First-time IAP setup
for a project without an organization can require the Google Cloud console;
Terraform cannot create that OAuth client programmatically. Coordinate this
with service creation using Cloud Run Security → IAP → Configure in IAP, then
verify the allowed account can sign in. Until configured, access stays
restricted and browser sign-in may fail. OAuth credentials are deliberately not
stored in this Terraform state.

See [Google's direct Cloud Run IAP setup](https://docs.cloud.google.com/run/docs/securing/identity-aware-proxy-cloud-run).

### Verification

```sh
terraform fmt -check -recursive
terraform init -backend=false -lockfile=readonly
terraform validate
```

A real root plan is still required to check existing dataset IDs, permissions,
API enablement, IAP readiness, and any organization policies.
