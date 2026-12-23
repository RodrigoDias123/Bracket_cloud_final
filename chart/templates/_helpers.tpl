{{/*
Expand the name of the chart.
*/}}
{{- define "bracket.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "bracket.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "bracket.labels" -}}
helm.sh/chart: {{ include "bracket.chart" . }}
{{ include "bracket.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "bracket.selectorLabels" -}}
app.kubernetes.io/name: {{ include "bracket.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
