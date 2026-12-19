Services: ${join(", ", sort([for s in services : s.name]))}
Ports   : ${ports}

%{ for key, s in services ~}
- ${s.name} (${s.protocol}/${s.port}, ${s.environment})%{ if length(s.tags) > 0 } tags: ${join(", ", [for k, v in s.tags : "${k}=${v}"])}%{ endif }
%{ endfor ~}
