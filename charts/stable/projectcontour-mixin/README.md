# projectcontour-mixin

![Version: 0.3.0](https://img.shields.io/badge/Version-0.3.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: 0.1.0](https://img.shields.io/badge/AppVersion-0.1.0-informational?style=flat-square)

Deploys a Contour HTTPProxy with optional TLS termination and an optional cert-manager Certificate for its TLS secret.

**Homepage:** <https://github.com/nolte/helm-charts-repo/tree/main/charts/stable/projectcontour-mixin>

## Installing the chart

```sh
helm repo add nolte-charts https://nolte.github.io/helm-charts-repo/
helm repo update
helm install projectcontour-mixin nolte-charts/projectcontour-mixin --namespace <namespace>
```

## Usage

The chart renders nothing with the default values. Each resource is toggled separately:

- `httpProxy.create=true` renders a Contour `HTTPProxy` named `httpProxy.name` in the release namespace
  with the virtual host `httpProxy.fqdn`, TLS termination using the secret `httpProxy.tls.secretName`, and
  the routes from `httpProxy.routes` copied verbatim into `spec.routes`. Set `httpProxy.tls.secretName: ""`
  to omit the `tls` block and serve the virtual host over plain HTTP.
- `certificate.create=true` renders a cert-manager `Certificate` that writes the TLS secret referenced by
  the HTTPProxy. By default its common name, secret name and DNS name are derived from the
  `httpProxy` values.

Always set `httpProxy.routes`: the default route to `argo-workflows-server:2746` is an example kept for
existing consumers.

All string values (including routes) are rendered through `tpl`, so they may reference other values,
e.g. `{{ .Release.Name }}`.

Prerequisites:

- [Contour](https://projectcontour.io/) with its CRDs installed (for `HTTPProxy`).
- [cert-manager](https://cert-manager.io/) and a matching issuer, only when `certificate.create=true`.

Minimal values:

```yaml
httpProxy:
  create: true
  fqdn: app.example.com
  tls:
    secretName: app-tls
  routes:
    - services:
        - name: my-app
          port: 8080
certificate:
  create: true
  dnsNames:
    - app.example.com
  issuerRef:
    kind: ClusterIssuer
    name: letsencrypt
```

The bundled `values-example.yaml` enables the HTTPProxy for an Argo Workflows server on port `2746`.

## Maintainers

| Name | Email | URL |
| ---- | ------ | --- |
| nolte |  | <https://github.com/nolte> |

## Source Code

* <https://github.com/nolte/helm-charts-repo>
* <https://github.com/projectcontour/contour>
* <https://github.com/cert-manager/cert-manager>

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| fullnameOverride | string | `""` | Unused by the templates (only referenced by the unused `projectcontour-mixin.fullname` helper); kept for chart convention. |
| nameOverride | string | `""` | Override the chart name used in the `app.kubernetes.io/name` label. |
| httpProxy.create | bool | `false` | Render the Contour `HTTPProxy`. |
| httpProxy.name | string | `"http-proxy"` | Name of the HTTPProxy resource. Rendered through `tpl`; falls back to `http-proxy` when empty. |
| httpProxy.fqdn | string | `"test.local"` | Fully qualified domain name of the virtual host (`spec.virtualhost.fqdn`). Rendered through `tpl`. |
| httpProxy.tls.secretName | string | `"httpproxy-tls"` | TLS secret used for TLS termination (`<name>` in the release namespace or a delegated `<namespace>/<name>`). Rendered through `tpl`. Set to `""` to omit the `tls` block and serve the virtual host over plain HTTP. |
| httpProxy.routes | list | one route to service `argo-workflows-server` on port `2746` | Contour route list, copied verbatim into `spec.routes` (rendered through `tpl`). See the HTTPProxy API reference for the accepted fields (`conditions`, `services`, `timeoutPolicy`, ...). Override it for every application; the default is an example kept for existing consumers. |
| certificate.create | bool | `false` | Render a cert-manager `Certificate` that issues the TLS secret for the HTTPProxy. |
| certificate.name | string | `"certificate"` | Name of the Certificate resource. Rendered through `tpl`. |
| certificate.commonName | string | value of `httpProxy.fqdn` | Certificate common name. Rendered through `tpl`. |
| certificate.secretName | string | value of `httpProxy.tls.secretName` | Secret the issued certificate is written to. Rendered through `tpl`. Set it explicitly when `httpProxy.tls.secretName` is empty. |
| certificate.dnsNames | list | value of `httpProxy.fqdn` | Subject alternative names; each entry is rendered through `tpl`. `dnsNames` is omitted when the list is empty. |
| certificate.issuerRef.kind | string | `"ClusterIssuer"` | Kind of the cert-manager issuer (`ClusterIssuer` or `Issuer`). Rendered through `tpl`. |
| certificate.issuerRef.name | string | `"selfsigned-cluster-issuer"` | Name of the cert-manager issuer. Rendered through `tpl`. |

----------------------------------------------
Generated by [helm-docs](https://github.com/norwoodj/helm-docs) from `charts/README.md.gotmpl` and the chart's `README.md.gotmpl`. Edit those templates or the `# --` comments in `values.yaml`, never this file.
