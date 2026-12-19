%{ for env, names in by_environment ~}
[${env}]
%{ for name in names ~}
${name} ansible_host=localhost ansible_port=${[for s in services : s.port if s.name == name][0]}
%{ endfor ~}

%{ endfor ~}
