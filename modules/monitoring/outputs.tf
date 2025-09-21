output "grafana_service" { value = "svc/${helm_release.kps.name}-grafana in namespace ${kubernetes_namespace.ns.metadata[0].name}" }
