resource "kubernetes_namespace" "ns" { metadata { name = var.namespace } }

resource "helm_release" "kps" {
  name       = var.release_name
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = var.chart
  version    = var.chart_version
  namespace  = kubernetes_namespace.ns.metadata[0].name
  values     = [file("${path.module}/values.yaml")]
  depends_on = [kubernetes_namespace.ns]
}
