{{/*
Expand the name of the chart.
*/}}
{{- define "trino-gateway.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "trino-gateway.fullname" -}}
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
{{- define "trino-gateway.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels, with commonLabels set over them so it can override any of them.
Returns YAML, so call it through fromYaml to add more labels to it.
*/}}
{{- define "trino-gateway.labels" -}}
{{- $labels := include "trino-gateway.selectorLabels" . | fromYaml }}
{{- $_ := set $labels "helm.sh/chart" (include "trino-gateway.chart" .) }}
{{- $_ := set $labels "app.kubernetes.io/managed-by" .Release.Service }}
{{- if .Chart.AppVersion }}
{{- $_ := set $labels "app.kubernetes.io/version" .Chart.AppVersion }}
{{- end }}
{{- range $key, $value := .Values.commonLabels }}
{{- $_ := set $labels $key $value }}
{{- end }}
{{- tpl (toYaml $labels) . }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "trino-gateway.selectorLabels" -}}
app.kubernetes.io/name: {{ include "trino-gateway.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "trino-gateway.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "trino-gateway.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
The HTTP port the gateway listens on. Defaults to the Trino Gateway default,
so that the port is only present in the rendered configuration file when it is
set explicitly.
*/}}
{{- define "trino-gateway.httpPort" -}}
{{- index .Values.config.serverConfig "http-server.http.port" | default 8080 }}
{{- end }}

{{/*
The HTTPS port the gateway listens on. Defaults to the Trino Gateway default,
so that the port is only present in the rendered configuration file when it is
set explicitly.
*/}}
{{- define "trino-gateway.httpsPort" -}}
{{- index .Values.config.serverConfig "http-server.https.port" | default 8443 }}
{{- end }}

{{/*
The port that the Ingress and the HTTPRoute send traffic to. The plain http
listener wins when both are enabled, so that TLS can end at the ingress or
Gateway API controller. The service then exposes the https port as its first
port, so the http port has to be one of the ports after it.
*/}}
{{- define "trino-gateway.routedPort" -}}
{{- if index .Values "config" "serverConfig" "http-server.http.enabled" }}
{{- $port := include "trino-gateway.httpPort" . }}
{{- if index .Values "config" "serverConfig" "http-server.https.enabled" }}
{{- $exposed := false }}
{{- range .Values.service.ports | default list | rest }}
{{- if eq (int .port) (int $port) }}
{{- $exposed = true }}
{{- end }}
{{- end }}
{{- if not $exposed }}
{{- fail (printf "Error: With http and https both enabled, the Ingress and the HTTPRoute send traffic to http port %s, which must be exposed as port %s in service.ports!" $port $port) }}
{{- end }}
{{- end }}
{{- $port }}
{{- else if index .Values "config" "serverConfig" "http-server.https.enabled" }}
{{- include "trino-gateway.httpsPort" . }}
{{- else }}
{{- fail "Error: Either https or http must be enabled in serverConfig!" }}
{{- end }}
{{- end }}
