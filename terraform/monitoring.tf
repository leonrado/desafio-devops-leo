# ==========================================
# Monitoring Stack - Prometheus & Grafana
# ==========================================
# This file deploys the kube-prometheus-stack using Helm
# The stack includes:
# - Prometheus Operator
# - Prometheus server
# - Grafana
# - AlertManager
# - Node Exporter
# - kube-state-metrics

# Namespace for monitoring stack
resource "kubernetes_namespace" "monitoring" {
  count = var.enable_monitoring ? 1 : 0

  metadata {
    name = "monitoring"

    labels = {
      name = "monitoring"
    }
  }

  depends_on = [module.eks]
}

# Helm Release for kube-prometheus-stack
resource "helm_release" "prometheus_stack" {
  count = var.enable_monitoring ? 1 : 0

  name       = "kube-prometheus-stack"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  version    = "~> 54.0"
  namespace  = kubernetes_namespace.monitoring[0].metadata[0].name

  # Wait for CRDs to be ready
  wait          = true
  wait_for_jobs = true
  timeout       = 600

  values = [
    yamlencode({
      # Prometheus configuration
      prometheus = {
        prometheusSpec = {
          # Retention settings
          retention = "15d"
          retentionSize = "10GB"

          # Storage configuration
          storageSpec = {
            volumeClaimTemplate = {
              spec = {
                storageClassName = "gp3"
                accessModes      = ["ReadWriteOnce"]
                resources = {
                  requests = {
                    storage = "20Gi"
                  }
                }
              }
            }
          }

          # Resource limits
          resources = {
            requests = {
              cpu    = "500m"
              memory = "1Gi"
            }
            limits = {
              cpu    = "1000m"
              memory = "2Gi"
            }
          }

          # Service monitor selector
          serviceMonitorSelectorNilUsesHelmValues = false
          podMonitorSelectorNilUsesHelmValues     = false
        }

        # Service configuration for external access
        service = {
          type = "ClusterIP"
        }
      }

      # Grafana configuration
      grafana = {
        enabled = true

        # Admin credentials (change in production!)
        adminPassword = "admin123"

        # Persistence
        persistence = {
          enabled          = true
          storageClassName = "gp3"
          size             = "10Gi"
        }

        # Service configuration
        service = {
          type = "LoadBalancer"
          annotations = {
            "service.beta.kubernetes.io/aws-load-balancer-type" = "nlb"
          }
        }

        # Resource limits
        resources = {
          requests = {
            cpu    = "250m"
            memory = "512Mi"
          }
          limits = {
            cpu    = "500m"
            memory = "1Gi"
          }
        }

        # Grafana dashboards
        dashboardProviders = {
          "dashboardproviders.yaml" = {
            apiVersion = 1
            providers = [
              {
                name            = "default"
                orgId           = 1
                folder          = ""
                type            = "file"
                disableDeletion = false
                editable        = true
                options = {
                  path = "/var/lib/grafana/dashboards/default"
                }
              }
            ]
          }
        }

        # Pre-configured dashboards
        dashboards = {
          default = {
            kubernetes-cluster = {
              gnetId     = 7249
              revision   = 1
              datasource = "Prometheus"
            }
            node-exporter = {
              gnetId     = 1860
              revision   = 27
              datasource = "Prometheus"
            }
            kubernetes-pods = {
              gnetId     = 6417
              revision   = 1
              datasource = "Prometheus"
            }
          }
        }
      }

      # AlertManager configuration
      alertmanager = {
        enabled = true

        alertmanagerSpec = {
          storage = {
            volumeClaimTemplate = {
              spec = {
                storageClassName = "gp3"
                accessModes      = ["ReadWriteOnce"]
                resources = {
                  requests = {
                    storage = "5Gi"
                  }
                }
              }
            }
          }

          resources = {
            requests = {
              cpu    = "100m"
              memory = "128Mi"
            }
            limits = {
              cpu    = "200m"
              memory = "256Mi"
            }
          }
        }
      }

      # Node exporter configuration
      nodeExporter = {
        enabled = true
      }

      # kube-state-metrics configuration
      kubeStateMetrics = {
        enabled = true
      }

      # Default rules
      defaultRules = {
        create = true
        rules = {
          alertmanager              = true
          etcd                      = false
          configReloaders           = true
          general                   = true
          k8s                       = true
          kubeApiserverAvailability = true
          kubeApiserverSlos         = true
          kubelet                   = true
          kubeProxy                 = true
          kubePrometheusGeneral     = true
          kubePrometheusNodeRecording = true
          kubernetesApps            = true
          kubernetesResources       = true
          kubernetesStorage         = true
          kubernetesSystem          = true
          kubeScheduler             = true
          kubeStateMetrics          = true
          network                   = true
          node                      = true
          nodeExporterAlerting      = true
          nodeExporterRecording     = true
          prometheus                = true
          prometheusOperator        = true
        }
      }
    })
  ]

  depends_on = [
    module.eks,
    kubernetes_namespace.monitoring
  ]
}

# ==========================================
# ServiceMonitor for PHP Application
# ==========================================
# This resource creates a ServiceMonitor to scrape metrics from the PHP app
# Note: Your PHP application needs to expose Prometheus metrics on /metrics

resource "kubernetes_manifest" "app_service_monitor" {
  count = var.enable_monitoring ? 1 : 0

  manifest = {
    apiVersion = "monitoring.coreos.com/v1"
    kind       = "ServiceMonitor"
    metadata = {
      name      = "php-app-metrics"
      namespace = var.app_namespace
      labels = {
        app     = "php-app"
        release = "kube-prometheus-stack"
      }
    }
    spec = {
      selector = {
        matchLabels = {
          app = "php-app"
        }
      }
      endpoints = [
        {
          port     = "http"
          path     = "/metrics"
          interval = "30s"
        }
      ]
    }
  }

  depends_on = [
    helm_release.prometheus_stack,
    kubernetes_namespace.app
  ]
}

# ==========================================
# Outputs
# ==========================================

output "grafana_service_name" {
  description = "Grafana service name"
  value       = var.enable_monitoring ? "kube-prometheus-stack-grafana" : null
}

output "prometheus_service_name" {
  description = "Prometheus service name"
  value       = var.enable_monitoring ? "kube-prometheus-stack-prometheus" : null
}
