# fritz-exporter

![Version: 1.2.0](https://img.shields.io/badge/Version-1.2.0-informational?style=flat-square) ![AppVersion: 2.6.2](https://img.shields.io/badge/AppVersion-2.6.2-informational?style=flat-square)

Deploys the fritz_exporter Prometheus exporter, which collects metrics from an AVM FRITZ!Box via TR-064, with an optional ServiceMonitor and optional ExternalSecret for the device credentials.

**Homepage:** <https://github.com/nolte/helm-charts-repo/tree/main/charts/stable/fritz-exporter>

## Installing the chart

```sh
helm repo add nolte-charts https://nolte.github.io/helm-charts-repo/
helm repo update
helm install fritz-exporter nolte-charts/fritz-exporter --namespace <namespace>
```

## Usage

The chart builds on the [k8s-at-home common library](https://github.com/k8s-at-home/library-charts/tree/main/charts/stable/common) (v4.5.2).
Keys not listed in the values table below follow that library's schema.

### Rendered resources

| Resource | Rendered when |
|----------|---------------|
| `Deployment` running [fritz_exporter](https://github.com/pdreker/fritz_exporter) | always |
| `Service` with port `metrics` (TCP 9787) | always |
| `ServiceMonitor` (`monitoring.coreos.com/v1`) scraping `/metrics` | `metrics.enabled: true` |
| `ExternalSecret` (`external-secrets.io/v1beta1`) per entry in `externalsecrets.secrets` | `externalsecrets.enabled: true` |

### Security defaults

The pod runs as UID/GID `65534` (the image itself declares no user and would run as root), with a
read-only root filesystem, all capabilities dropped, the `RuntimeDefault` seccomp profile, no mounted
ServiceAccount token and modest resource requests/limits. Override `podSecurityContext`,
`securityContext`, `resources` or `automountServiceAccountToken` if your environment needs otherwise.

### Prerequisites

- A FRITZ!Box reachable from the cluster with TR-064 enabled and a user allowed to read its status.
- For `metrics.enabled`: the Prometheus Operator CRDs.
- For `externalsecrets.enabled`: the External Secrets Operator and a `SecretStore` named `vault-backend`
  in the release namespace that can read the configured Vault paths.

### FRITZ!Box credentials

The exporter reads `FRITZ_HOSTNAME`, `FRITZ_USERNAME` and `FRITZ_PASSWORD` from its environment.
With `externalsecrets.enabled: true` the chart creates the Secret `fritz-creds` from Vault and mounts
every Secret listed in `externalsecrets.secrets` into the container via `envFrom` (entries already present
in `envFrom` are not added twice). Without `externalsecrets`, reference a self-managed Secret through `envFrom`.

The default Vault paths (`secrets-tf/data/services/router-fritz-box/...`) match the maintainer's home-lab
Vault layout; override `externalsecrets.secrets` for any other setup.

```yaml
externalsecrets:
  enabled: true
  secrets:
    fritz-creds:
      data:
        - key: secrets-tf/data/services/router-fritz-box/users/admin
          name: FRITZ_HOSTNAME
          property: endpoint
        - key: secrets-tf/data/services/router-fritz-box/users/admin
          name: FRITZ_USERNAME
          property: username
        - key: secrets-tf/data/services/router-fritz-box/users/admin
          name: FRITZ_PASSWORD
          property: password

metrics:
  enabled: true
  serviceMonitor:
    labels:
      release: prometheus
    interval: 60s
```

## Maintainers

| Name | Email | URL |
| ---- | ------ | --- |
| nolte |  | <https://github.com/nolte> |

## Source Code

* <https://github.com/nolte/helm-charts-repo/tree/main/charts/stable/fritz-exporter>
* <https://github.com/pdreker/fritz_exporter>
* <https://github.com/k8s-at-home/library-charts/tree/main/charts/stable/common>

## Requirements

Kubernetes: `>=1.16.0-0`

| Repository | Name | Version |
|------------|------|---------|
| https://library-charts.k8s-at-home.com | common | 4.5.2 |
| https://nolte.github.io/helm-charts-repo/ | externalsecrets(external-secrets-manifests) | 1.1.0 |

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| global.labels | object | `{}` | Additional labels added to all resources rendered by the common library and the ServiceMonitor. Helm templates can be used. |
| global.annotations | object | `{}` | Additional annotations added to all resources rendered by the common library. Helm templates can be used. |
| image.repository | string | `"pdreker/fritz_exporter"` | Container image repository of the fritz_exporter. |
| image.tag | string | `"2.6.2"` | Container image tag. Kept in sync with the chart `appVersion`. |
| image.pullPolicy | string | `"IfNotPresent"` | Image pull policy (`Always`, `IfNotPresent` or `Never`). |
| controller.strategy | string | `"RollingUpdate"` | Update strategy of the Deployment (`RollingUpdate` or `Recreate`). |
| env | object | See below | Environment variables passed to the exporter container, as a map of name to value. The exporter is configured via `FRITZ_*` variables (e.g. `FRITZ_HOSTNAME`, `FRITZ_USERNAME`, `FRITZ_PASSWORD`), see the [fritz_exporter docs](https://github.com/pdreker/fritz_exporter). Keep credentials in a Secret: with `externalsecrets.enabled` the created Secrets are mounted automatically, otherwise reference your own via `envFrom`. |
| env.TZ | string | `"UTC"` | Container timezone. |
| envFrom | list | `[]` | Additional `envFrom` sources for the exporter container, e.g. a self-managed Secret holding `FRITZ_HOSTNAME`, `FRITZ_USERNAME` and `FRITZ_PASSWORD`. With `externalsecrets.enabled` every Secret in `externalsecrets.secrets` is appended automatically (unless already listed here). |
| automountServiceAccountToken | bool | `false` | Mount the ServiceAccount token into the pod. The exporter does not talk to the Kubernetes API. |
| podSecurityContext | object | See values.yaml | Pod security context. The image declares no USER (runs as root), so a non-root UID/GID is set explicitly. |
| securityContext | object | See values.yaml | Security context of the exporter container. The exporter needs no writable root filesystem and no capabilities. |
| resources | object | See values.yaml | Resource requests and limits of the exporter container. |
| service | object | See values.yaml | Service exposing the exporter. Only the `metrics` port (TCP 9787, the exporter's default listen port) is enabled; the library's default `http` port is disabled. |
| metrics.enabled | bool | `false` | Render a Prometheus Operator `ServiceMonitor` scraping `/metrics` on the `metrics` port. Requires the `monitoring.coreos.com/v1` CRDs in the cluster. |
| metrics.serviceMonitor.labels | object | `{}` | Additional labels for the ServiceMonitor, e.g. to match the `serviceMonitorSelector` of your Prometheus. |
| metrics.serviceMonitor.interval | string | `""` | Scrape interval, e.g. `60s`. Empty uses the Prometheus default. |
| metrics.serviceMonitor.scrapeTimeout | string | `""` | Scrape timeout, e.g. `30s`. Must not exceed `interval`. Empty uses the Prometheus default. |
| externalsecrets.enabled | bool | `false` | Deploy the bundled `external-secrets-manifests` subchart, which renders one `ExternalSecret` per entry in `externalsecrets.secrets` and mounts each created Secret into the container via `envFrom`. Requires the External Secrets Operator and a `SecretStore` named `vault-backend`. |
| externalsecrets.secrets | object | See values.yaml | ExternalSecrets to create, keyed by the target Secret name. Each `data` entry maps a remote `key`/`property` (Vault KV path) to a Secret key `name`. The default creates the Secret `fritz-creds` with `FRITZ_HOSTNAME`, `FRITZ_USERNAME` and `FRITZ_PASSWORD`. The default Vault paths (`secrets-tf/...`) are specific to the maintainer's home-lab Vault layout and kept for compatibility; override them for any other setup. |

----------------------------------------------
Generated by [helm-docs](https://github.com/norwoodj/helm-docs) from `charts/README.md.gotmpl` and the chart's `README.md.gotmpl`. Edit those templates or the `# --` comments in `values.yaml`, never this file.
