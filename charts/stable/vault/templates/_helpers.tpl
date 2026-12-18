{{/*
Chart name, used for the app.kubernetes.io/name label.
Helper names use the prefix "vault-config." to avoid clashes with the helpers of the HashiCorp Vault chart.
*/}}
{{- define "vault-config.name" -}}
{{- .Chart.Name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Chart name and version, used for the helm.sh/chart label.
*/}}
{{- define "vault-config.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels.
*/}}
{{- define "vault-config.labels" -}}
helm.sh/chart: {{ include "vault-config.chart" . }}
app.kubernetes.io/name: {{ include "vault-config.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}
