# argo-workflow-mixin

![Version: 0.10.0](https://img.shields.io/badge/Version-0.10.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: 1.16.0](https://img.shields.io/badge/AppVersion-1.16.0-informational?style=flat-square)

Argo Workflows WorkflowTemplates, hook Workflows and optional CronWorkflows that run Terragrunt or bash configuration jobs with Vault-injected credentials, plus the supporting ServiceAccount, RBAC and endpoint ConfigMap.

**Homepage:** <https://github.com/nolte/helm-charts-repo/tree/main/charts/stable/argo-workflow-mixin>

## Installing the chart

```sh
helm repo add nolte-charts https://nolte.github.io/helm-charts-repo/
helm repo update
helm install argo-workflow-mixin nolte-charts/argo-workflow-mixin --namespace <namespace>
```

## Usage

The chart adds configuration jobs to an application deployed by ArgoCD. With default values it renders nothing.

Rendered resources:

- For every entry in `configurationWorkflows`:
  - a `WorkflowTemplate` named after the key. The pod gets Vault agent annotations (role `argo-workflows`,
    S3 credentials from `secrets-tf/services/s3/users/admin` as `AWS_SHARED_CREDENTIALS_FILE`), checks out
    `source.repo` to `/src` (`source.revision`, default `main`), changes into `source.path` when set and runs
    `terragrunt run --all <terraform.action>` (`type: terragrunt`; requires the redesigned Terragrunt CLI, e.g. Terragrunt 1.x — images with older Terragrunt releases fail since chart 0.10.0) and/or the lines
    from `script.source`. Runs of the same entry are serialized by a mutex.
  - a `Workflow` with the `argocd.argoproj.io/hook` annotation (`argocdHook` of the entry, else
    `global.argocd.hook`, default `PostSync`) that runs the template during an ArgoCD sync.
  - a `CronWorkflow` when `schedules` is set, to re-apply the configuration periodically and revert drift.
- `ConfigMap` `tf-static-endpoints` (`cmTfStaticEndpoints.create`) with `AWS_S3_ENDPOINT`, `AWS_ENDPOINT_URL_S3`,
  `VAULT_ADDR` and `KEYCLOAK_URL`; every workflow loads it via `envFrom` (marked `optional`).
- `ServiceAccount` (`serviceAccount.create`) and roles/bindings for the Argo executor
  (`role.executor` / `roleBinding.executor`), the Terraform Kubernetes state backend (`role.tfState` /
  `roleBinding.tfState`) and Vault injection (`role.vaultInjector` / `roleBinding.vaultInjector`).
  The workflows only run as this ServiceAccount with `serviceAccount.useInWorkflows: true`; otherwise they use the
  Argo Workflows default ServiceAccount (for example `controller.workflowDefaults.spec.serviceAccountName`).

Security notes:

- `role.tfState` grants full read/write access to `secrets` and `leases`, `role.vaultInjector` grants
  `pods/exec`. Keep the scope namespaced: `roleBinding.type: Role` renders a `RoleBinding`, which limits even a
  `ClusterRole` to the release namespace; `roleBinding.type: ClusterRole` renders a `ClusterRoleBinding` and
  grants these permissions in every namespace.
- The default ServiceAccount name `argo-workflows-executer` (spelling kept for compatibility) may be referenced by
  Vault Kubernetes auth roles; changing it requires updating those roles.

Prerequisites:

- Argo Workflows (CRDs and controller) in the cluster; ArgoCD for the hook `Workflow`.
- Vault with the Agent Injector and a Kubernetes auth role `argo-workflows` that can read the injected secret paths.
- An S3-compatible Terraform state backend reachable at `cmTfStaticEndpoints.s3`.

Minimal example:

```yaml
cmTfStaticEndpoints:
  create: true
configurationWorkflows:
  configure-dns:
    type: terragrunt
    terraform:
      action: apply
    schedules:
      - "17 * * * *"
    source:
      repo: https://github.com/example/infra.git
      path: ./dns
      revision: main
```

A complete example with bash and terragrunt workflows, Vault secret templates and extra environment variables is
provided in `values-example.yaml`.

## Maintainers

| Name | Email | URL |
| ---- | ------ | --- |
| nolte |  | <https://github.com/nolte> |

## Source Code

* <https://github.com/nolte/helm-charts-repo>
* <https://github.com/argoproj/argo-workflows>
* <https://github.com/gruntwork-io/terragrunt>

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| fullnameOverride | string | `""` | Override the full resource name prefix (default: `<release>-<chart>`). |
| nameOverride | string | `""` | Override the chart name used in resource names and the `app.kubernetes.io/name` label. |
| cmTfStaticEndpoints | object | see keys below | ConfigMap `tf-static-endpoints` with service endpoints exported as environment variables into every workflow (`envFrom`). All endpoint values are rendered with `tpl`. The workflows always reference this ConfigMap, but as `optional`: when it is neither created here nor provided otherwise, the variables are simply not set. |
| cmTfStaticEndpoints.create | bool | `false` | Create the `tf-static-endpoints` ConfigMap. |
| cmTfStaticEndpoints.s3 | string | `"http://minio.minio.svc"` | S3 endpoint for the Terraform state backend; exported as `AWS_S3_ENDPOINT` and `AWS_ENDPOINT_URL_S3`. |
| cmTfStaticEndpoints.vaultEndpoint | string | `"http://vault.vault.svc:8200"` | Vault address; exported as `VAULT_ADDR`. |
| cmTfStaticEndpoints.keycloak | string | `"http://keycloak.keycloak.svc"` | Keycloak base URL; exported as `KEYCLOAK_URL`. |
| global.argocd.hook | string | `"PostSync"` | Default value of the `argocd.argoproj.io/hook` annotation on the generated hook `Workflow` (e.g. `PreSync`, `Sync`, `PostSync`). Rendered with `tpl`. |
| global.workflow.terragrunt.image | string | `"alpine/terragrunt:1.15.3"` | no-color`); images must ship a Terragrunt release with that CLI (verified with Terragrunt 1.0.4 in `alpine/terragrunt:1.15.3`). Older images fail with an unknown command/flag error. |
| role.tfState.create | bool | `false` | Create a role granting full access (list/get/watch/create/update/patch/delete) to `secrets` and `coordination.k8s.io/leases` (Terraform `kubernetes` state backend). Name suffix `-state`. Security: as `ClusterRole` bound via `ClusterRoleBinding` this grants read/write access to every Secret in the cluster; prefer `role.type: Role` or a namespaced `RoleBinding`. |
| role.tfState.name | string | `""` | Base name of the state role (and its binding). Empty by default so it falls back to `role.vaultInjector.name` (the name source before chart 0.10.0, keeps existing role names), then to the chart fullname. |
| role.type | string | `"ClusterRole"` | Kind of the roles to create: `ClusterRole` or `Role` (namespaced). A `ClusterRole` only grants cluster-wide permissions when bound by a `ClusterRoleBinding` (`roleBinding.type: ClusterRole`). |
| role.vaultInjector.create | bool | `false` | Create a role granting `pods/exec` create and `pods` get/watch/patch. Name suffix `-vault`. Security: `pods/exec` allows executing commands in every pod within the role's scope. |
| role.vaultInjector.name | string | `"argo-workflows-execution"` | Base name of the vault role (fallback for the state role name). Defaults to the chart fullname when empty. |
| role.executor.create | bool | `false` | Create a role allowing the Argo executor to create/patch `workflowtaskresults`. Name suffix `-executor`. |
| role.executor.name | string | `"argo-workflows-execution"` | Base name of the executor role. Defaults to the chart fullname when empty. |
| roleBinding.tfState.create | bool | `false` | Bind the state role to the ServiceAccount. |
| roleBinding.type | string | `"Role"` | Binding kind selector: `Role` renders a namespaced `RoleBinding`, `ClusterRole` renders a `ClusterRoleBinding`. The referenced role kind follows `role.type`. A `RoleBinding` to a `ClusterRole` grants its permissions only in the release namespace; a `ClusterRoleBinding` grants them in all namespaces. The subject is the ServiceAccount `serviceAccount.name` in the release namespace. |
| roleBinding.vaultInjector.create | bool | `false` | Bind the vault role to the ServiceAccount. |
| roleBinding.executor.create | bool | `false` | Bind the executor role to the ServiceAccount. |
| serviceAccount.annotations | object | `{}` | Annotations added to the ServiceAccount. |
| serviceAccount.create | bool | `false` | Create a ServiceAccount used as subject of the role bindings. |
| serviceAccount.name | string | `"argo-workflows-executer"` | Name of the ServiceAccount (created or existing). Falls back to the fullname (create) or `default`. The spelling `executer` is kept on purpose: Vault Kubernetes auth roles may be bound to this name. |
| serviceAccount.useInWorkflows | bool | `false` | Set `serviceAccountName` to this ServiceAccount on the generated `WorkflowTemplate`, hook `Workflow` and `CronWorkflow`, so the workflow pods run with the RBAC created by this chart. When `false`, the pods use the Argo Workflows default (`controller.workflowDefaults` or the namespace `default` ServiceAccount). |
| configurationWorkflows | object | `{}` (nothing rendered) | Map of configuration workflows; each key becomes the name of a `WorkflowTemplate`, an ArgoCD hook `Workflow` and, if `schedules` is set, a `CronWorkflow`. Per entry: `type` (`terragrunt` (default) runs `terragrunt run --all <action>`, any other value only runs `script.source`), `terraform.action` (e.g. `plan`, `apply`; required for `type: terragrunt`), `source.repo`/`source.path`/`source.revision` (git artifact checked out to `/src`; the script changes into `source.path` when set; `revision` defaults to `main` when only `repo` is set), `script.image` / `script.source` (custom image and extra bash lines), `extraSourceElements` (list of bash lines run before the main command), `extraAnnotations` (pod annotations, e.g. additional Vault agent secrets), `extraEnv` (name/value/valueFrom, rendered with `tpl`), `extraEnvFrom` (envFrom entries), `argocdHook` (per-workflow override of `global.argocd.hook`), `schedules` (list of cron expressions) and `timezone`. See the commented example in `values.yaml` and `values-example.yaml`. |

----------------------------------------------
Generated by [helm-docs](https://github.com/norwoodj/helm-docs) from `charts/README.md.gotmpl` and the chart's `README.md.gotmpl`. Edit those templates or the `# --` comments in `values.yaml`, never this file.
