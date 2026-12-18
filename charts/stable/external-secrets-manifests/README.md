# external-secrets-manifests

![Version: 2.0.0](https://img.shields.io/badge/Version-2.0.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: 1.16.0](https://img.shields.io/badge/AppVersion-1.16.0-informational?style=flat-square)

Deploys an External Secrets Operator SecretStore for HashiCorp Vault (Kubernetes auth) and one ExternalSecret per configured entry, so Git-managed manifests stay free of plain-text secrets.

**Homepage:** <https://github.com/nolte/helm-charts-repo/tree/main/charts/stable/external-secrets-manifests>

## Installing the chart

```sh
helm repo add nolte-charts https://nolte.github.io/helm-charts-repo/
helm repo update
helm install external-secrets-manifests nolte-charts/external-secrets-manifests --namespace <namespace>
```

## Usage

The chart renders plain [External Secrets Operator](https://external-secrets.io/) resources that read secrets from HashiCorp Vault, so the values committed to Git contain only references, never secret values.

### Rendered resources

| Resource | Rendered when | Notes |
|----------|---------------|-------|
| `SecretStore` (`secretstore.name`, default `vault-backend`) | `secretstore.create: true` | Vault provider, KV version `secretstore.kvVersion` (default `v2`), Kubernetes auth |
| `ServiceAccount` | `secretstore.create: true` and `secretstore.serviceAccount.create: true` | Name from `secretstore.serviceAccount.name` |
| `ExternalSecret` | one per entry in `secrets` | Refresh interval `refreshInterval` (default `1h`, overridable per entry), creation policy `Owner`, references the `SecretStore` `secretstore.name` |

### Prerequisites

* External Secrets Operator **0.16.0 or newer** with its CRDs installed. The chart renders API `external-secrets.io/v1`, which ESO serves since 0.16.0; ESO 0.17.0 and newer no longer serve `v1beta1`.
* A reachable Vault server with a KV engine (version `secretstore.kvVersion`) mounted at `secretstore.path`.
* The Vault Kubernetes auth method enabled at `secretstore.mountPath`, with a role (`secretstore.role`) bound to the ServiceAccount and namespace of this release.

### Example

```yaml
secretstore:
  create: true
  serviceAccount:
    create: true
secrets:
  gitea-admin-secret:
    additionalLabels:
      app.kubernetes.io/part-of: gitea
    data:
      - name: password                     # key in the Kubernetes Secret
        key: services/gitea/users/admin    # path of the Vault secret
        property: password                 # field inside the Vault secret
```

A complete example is available in [`values-example.yaml`](values-example.yaml).

### Upgrading from 1.x

Version 2.0.0 switches both resources from `external-secrets.io/v1beta1` to `external-secrets.io/v1`. Upgrade the External Secrets Operator to 0.16.0 or newer before upgrading this chart. The values of 1.x keep working unchanged; `fullnameOverride` was removed because no template used it.

## Maintainers

| Name | Email | URL |
| ---- | ------ | --- |
| nolte |  | <https://github.com/nolte> |

## Source Code

* <https://github.com/nolte/helm-charts-repo>
* <https://github.com/external-secrets/external-secrets>
* <https://github.com/hashicorp/vault>

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| nameOverride | string | `""` | Override the chart name used in the `app.kubernetes.io/name` label. |
| secretstore | object | see keys below | Settings for the Vault-backed `SecretStore` that all ExternalSecrets reference. |
| secretstore.name | string | `"vault-backend"` | Name of the `SecretStore`. Used for the rendered store and as `secretStoreRef.name` of every `ExternalSecret`. |
| secretstore.create | bool | `false` | Render the `SecretStore` `secretstore.name`. Set to `false` if a store with that name already exists in the namespace. |
| secretstore.path | string | `"secrets-tf"` | Mount path of the Vault KV secrets engine (`spec.provider.vault.path`). |
| secretstore.kvVersion | string | `"v2"` | Version of the Vault KV secrets engine mounted at `secretstore.path` (`v1` or `v2`). |
| secretstore.server | string | `"http://vault.vault.svc:8200"` | URL of the Vault server, reachable from the External Secrets Operator. |
| secretstore.role | string | `"external-secrets"` | Vault Kubernetes auth role the ServiceAccount token is exchanged for. |
| secretstore.mountPath | string | `"kubernetes"` | Mount path of the Vault Kubernetes auth method. |
| secretstore.serviceAccount | object | see keys below | ServiceAccount whose token is used to authenticate against Vault. |
| secretstore.serviceAccount.create | bool | `false` | Render the ServiceAccount. Only takes effect when `secretstore.create` is `true`. |
| secretstore.serviceAccount.name | string | `"external-secrets"` | Name of the ServiceAccount referenced by the `SecretStore` (created or pre-existing). |
| refreshInterval | string | `"1h"` | Default `spec.refreshInterval` of every `ExternalSecret` (Go duration, for example `1h` or `15m`; `0s` fetches the secret only once). Can be overridden per entry with `secrets.<name>.refreshInterval`. |
| secrets | object | `{}` (no ExternalSecrets) | Map of ExternalSecrets to render. The map key is used (through `tpl`) as name of both the `ExternalSecret` and the resulting Kubernetes `Secret`. Each entry supports `additionalLabels` (map, added to the generated Secret), `refreshInterval` (overrides the global `refreshInterval`) and `data`, a list of items with `name` (key in the Kubernetes Secret), `key` (Vault secret path) and `property` (field inside the Vault secret). All of `name`, `key` and `property` are rendered with `tpl`. See `values-example.yaml` for a complete example. |

----------------------------------------------
Generated by [helm-docs](https://github.com/norwoodj/helm-docs) from `charts/README.md.gotmpl` and the chart's `README.md.gotmpl`. Edit those templates or the `# --` comments in `values.yaml`, never this file.
