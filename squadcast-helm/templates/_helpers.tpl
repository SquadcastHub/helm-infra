{{/*
Expand the name of the chart.
*/}}
{{- define "squadcast-helm.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "squadcast-helm.fullname" -}}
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

{{- define "squadcast-helm.containerName" -}}
{{- if .Values.overrideContainerStartCommand.enabled }}
{{- .Values.overrideContainerStartCommand.containerName | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "squadcast-helm.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "squadcast-helm.labels" -}}
helm.sh/chart: {{ include "squadcast-helm.chart" . }}
{{ include "squadcast-helm.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "squadcast-helm.selectorLabels" -}}
run: {{ .Release.Name }}
{{- end }}

{{/*
Annotations
*/}}
{{- define "squadcast-helm.annotations" -}}
meta.helm.sh/release-name: {{ .Release.Name }}
meta.helm.sh/release-namespace: {{ .Release.Namespace }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "squadcast-helm.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "squadcast-helm.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}


{{/*
ARN of the IAM role that the aws-secret-fetcher init container assumes.
Only used when aws.roleAuth.enabled is true.
*/}}
{{- define "squadcast-helm.awsRoleArn" -}}
{{- $account := required "aws.accountId is required when aws.roleAuth.enabled is true" .Values.aws.accountId -}}
{{- $role := required "aws.roleName is required when aws.roleAuth.enabled is true" .Values.aws.roleName -}}
{{- if not (kindIs "string" $account) -}}
{{- fail "aws.accountId must be a quoted string, for example \"123456789012\"" -}}
{{- end -}}
{{- range .Values.env -}}
{{- if has .name (list "AWS_ACCESS_KEY" "AWS_SECRET_KEY") -}}
{{- fail (printf "remove %s from env when aws.roleAuth.enabled is true" .name) -}}
{{- end -}}
{{- end -}}
{{- printf "arn:aws:iam::%s:role/%s" $account $role -}}
{{- end }}

{{/*
Env for the aws-secret-fetcher init container: the service's env without AWS
credential variables, so nothing can take precedence over the role.
*/}}
{{- define "squadcast-helm.fetcherEnv" -}}
{{- $blocked := list "AWS_ACCESS_KEY_ID" "AWS_SECRET_ACCESS_KEY" "AWS_SESSION_TOKEN" "AWS_ROLE_ARN" "AWS_WEB_IDENTITY_TOKEN_FILE" -}}
{{- $env := list -}}
{{- range .Values.env -}}
{{- if not (has .name $blocked) -}}
{{- $env = append $env . -}}
{{- end -}}
{{- end -}}
{{- if $env -}}
{{- toYaml $env -}}
{{- end -}}
{{- end }}
