{{/* Service keys rendered by every template, in install order. */}}
{{- define "kubelift.serviceKeys" -}}api consumer frontend authz{{- end }}

{{/* Selector labels. Immutable once a Deployment exists: never add to these casually. */}}
{{- define "kubelift.selectorLabels" -}}
app: {{ .svc.name }}
{{- with .svc.selectorLabels }}
{{ toYaml . }}
{{- end }}
{{- end }}

{{- define "kubelift.labels" -}}
{{ include "kubelift.selectorLabels" . }}
app.kubernetes.io/name: {{ .svc.name }}
app.kubernetes.io/instance: {{ .root.Release.Name }}
app.kubernetes.io/component: {{ .key }}
app.kubernetes.io/part-of: kubelift
app.kubernetes.io/managed-by: {{ .root.Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .root.Chart.Name .root.Chart.Version }}
{{- with .root.Values.global.labels }}
{{ toYaml . }}
{{- end }}
{{- end }}

{{- define "kubelift.image" -}}
{{- $repo := required (printf "%s.image.repository is required" .key) .svc.image.repository -}}
{{- $tag := required (printf "%s.image.tag is required (pin a version, not latest)" .key) .svc.image.tag -}}
{{- with .root.Values.global.imageRegistry }}{{ . }}/{{ end }}{{ $repo }}:{{ $tag }}
{{- end }}

{{- define "kubelift.serviceAccountName" -}}
{{- default .svc.name .svc.serviceAccount.name -}}
{{- end }}
