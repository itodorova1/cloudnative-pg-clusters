{{/*
Expand the name of the chart.
*/}}
{{- define "cnpg-cluster.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "cnpg-cluster.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "cnpg-cluster.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "cnpg-cluster.labels" -}}
helm.sh/chart: {{ include "cnpg-cluster.chart" . }}
{{ include "cnpg-cluster.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "cnpg-cluster.selectorLabels" -}}
app.kubernetes.io/name: {{ include "cnpg-cluster.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: cloudnative-pg
{{- end }}

{{/*
Allow the release namespace to be overridden
*/}}
{{- define "cnpg-cluster.namespace" -}}
  {{- if .Values.namespaceOverride -}}
    {{- .Values.namespaceOverride -}}
  {{- else -}}
    {{- .Release.Namespace -}}
  {{- end -}}
{{- end -}}

{{/*
Get the PostgreSQL major version from .Values.image.tag or default
*/}}
{{- define "cnpg-cluster.postgresqlMajor" -}}
{{- if .Values.image.tag }}
{{- index (regexSplit "\\." (toString .Values.image.tag) 2) 0 }}
{{- else }}
{{- 15 }}
{{- end }}
{{- end -}}

{{/*
Cluster Image Name
*/}}
{{- define "cnpg-cluster.imageName" -}}
{{- printf "%s:%s" .Values.image.repository (.Values.image.tag | default .Chart.AppVersion) }}
{{- end -}}

{{/*
Cluster Image
*/}}
{{- define "cnpg-cluster.image" }}
{{- if .Values.imageCatalog.create }}
imageCatalogRef:
  apiGroup: postgresql.cnpg.io
  kind: ImageCatalog
  name: {{ include "cnpg-cluster.fullname" . }}
  major: {{ include "cnpg-cluster.postgresqlMajor" . }}
{{- else }}
imageName: {{ include "cnpg-cluster.imageName" . }}
{{- end }}
{{- end }}

{{/*
Postgres UID
*/}}
{{- define "cnpg-cluster.postgresUID" -}}
  {{- if and .Values.postgresUID (ge (int .Values.postgresUID) 0) -}}
    {{- .Values.postgresUID }}
  {{- else -}}
    {{- 26 -}}
  {{- end -}}
{{- end -}}

{{/*
Postgres GID
*/}}
{{- define "cnpg-cluster.postgresGID" -}}
  {{- if and .Values.postgresGID (ge (int .Values.postgresGID) 0) -}}
    {{- .Values.postgresGID }}
  {{- else -}}
    {{- 26 -}}
  {{- end -}}
{{- end -}}

{{/*
Create the name of the service account to use
*/}}
{{- define "cnpg-cluster.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "cnpg-cluster.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Credentials Helpers
*/}}
{{- define "cnpg-cluster.s3Credentials" -}}
{{- if .s3Credentials }}
s3Credentials:
  accessKeyId:
    name: {{ .s3Credentials.accessKeyId.name }}
    key: {{ .s3Credentials.accessKeyId.key }}
  secretAccessKey:
    name: {{ .s3Credentials.secretAccessKey.name }}
    key: {{ .s3Credentials.secretAccessKey.key }}
  {{- if .s3Credentials.region }}
  region: {{ .s3Credentials.region }}
  {{- end }}
{{- end }}
{{- end -}}

{{- define "cnpg-cluster.azureCredentials" -}}
{{- if .azureCredentials }}
azureCredentials:
  connectionString:
    name: {{ .azureCredentials.connectionString.name }}
    key: {{ .azureCredentials.connectionString.key }}
{{- end }}
{{- end -}}

{{- define "cnpg-cluster.googleCredentials" -}}
{{- if .googleCredentials }}
googleCredentials:
  gkeEnvironment: {{ .googleCredentials.gkeEnvironment }}
  {{- if .googleCredentials.applicationCredentials }}
  applicationCredentials:
    name: {{ .googleCredentials.applicationCredentials.name }}
    key: {{ .googleCredentials.applicationCredentials.key }}
  {{- end }}
{{- end }}
{{- end -}}
