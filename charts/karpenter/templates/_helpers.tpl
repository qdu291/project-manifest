# Dynamic using the kubelet values
{{- define "checkKubeletEnable" -}}
  {{- $key := .key }}

  {{- $localKubelet := .ec2NodeClass.kubelet | default dict }}
  {{- $globalKubelet := .Values.ec2NodeClass.global.kubelet | default dict }}

  {{- $local := index $localKubelet $key | default dict }}
  {{- $global := index $globalKubelet $key | default dict }}

  {{- if hasKey $local "enable" }}
    {{- $local.enable }}
  {{- else if hasKey $global "enable" }}
    {{- $global.enable }}
  {{- else }}true
  {{- end }}
{{- end }}

# Merge local and global requirements
{{- define "mergeRequirements" -}}
  {{- $local := index . 0 | default list }}
  {{- $global := index . 1 | default list }}

  {{- $localKeys := list -}}
  {{- range $local }}
    {{- $localKeys = append $localKeys .key -}}
  {{- end -}}

  {{- $filteredGlobals := list -}}
  {{- range $g := $global }}
    {{- if not (has $g.key $localKeys) }}
      {{- $filteredGlobals = append $filteredGlobals $g -}}
    {{- end -}}
  {{- end -}}

  {{- $merged := concat $local $filteredGlobals -}}
  {{- if gt (len $merged) 0 }}
{{ toYaml $merged }}
  {{- end }}
{{- end -}}
