# Desafio DevOps - Modernização de Aplicação PHP

[![CI/CD Pipeline](https://github.com/dantedashkov/desafio-devops-leo/actions/workflows/ci.yml/badge.svg)](https://github.com/dantedashkov/desafio-devops-leo/actions/workflows/ci.yml)
[![Docker Image](https://img.shields.io/docker/v/dantedashkov/php-devops-challenge?label=docker)](https://hub.docker.com/r/dantedashkov/php-devops-challenge)

Este repositório contém a solução completa para o desafio técnico de Analista DevOps, implementando as melhores práticas de containerização, CI/CD, Infrastructure as Code (IaC) e observabilidade para uma aplicação PHP.

## 📋 Sumário

- [Visão Geral](#-visão-geral)
- [Arquitetura da Solução](#-arquitetura-da-solução)
- [Estrutura do Projeto](#-estrutura-do-projeto)
- [Etapa 1: Containerização](#-etapa-1-containerização)
- [Etapa 2: Pipeline de CI](#-etapa-2-pipeline-de-ci)
- [Etapa 3: Infraestrutura como Código](#-etapa-3-infraestrutura-como-código)
- [Etapa 4: Estratégia de Observabilidade](#-etapa-4-estratégia-de-observabilidade)
- [Como Usar](#-como-usar)
- [Implementação de CD](#-implementação-de-cd)
- [Melhorias Futuras](#-melhorias-futuras)

## 🎯 Visão Geral

Este projeto demonstra a transformação de uma aplicação PHP legada com processo de deploy manual para uma arquitetura moderna, escalável e automatizada utilizando:

- **Docker** para containerização
- **GitHub Actions** para CI/CD
- **Terraform** para Infrastructure as Code
- **Amazon EKS** para orquestração de containers
- **Prometheus & Grafana** para observabilidade

## 🏗️ Arquitetura da Solução

```
┌─────────────────────────────────────────────────────────────────┐
│                         GitHub Repository                        │
│  ┌────────────┐  ┌─────────────┐  ┌──────────────┐             │
│  │    Code    │  │  Dockerfile │  │  Terraform   │             │
│  └──────┬─────┘  └──────┬──────┘  └──────┬───────┘             │
└─────────┼───────────────┼────────────────┼──────────────────────┘
          │               │                │
          ▼               ▼                ▼
    ┌─────────────────────────────────────────────┐
    │        GitHub Actions (CI/CD)               │
    │  ┌──────────┐  ┌──────────┐  ┌──────────┐  │
    │  │  Build   │→ │ Security │→ │   Push   │  │
    │  └──────────┘  └──────────┘  └──────────┘  │
    └────────────────────┬────────────────────────┘
                         ▼
                   Docker Hub
                         │
    ┌────────────────────┼────────────────────────┐
    │              AWS Cloud                      │
    │    ┌─────────────────────────────────┐     │
    │    │       VPC (10.0.0.0/16)         │     │
    │    │  ┌──────────┐   ┌──────────┐   │     │
    │    │  │  Public  │   │ Private  │   │     │
    │    │  │ Subnets  │   │ Subnets  │   │     │
    │    │  └────┬─────┘   └────┬─────┘   │     │
    │    │       │              │          │     │
    │    │  ┌────▼──────────────▼──────┐  │     │
    │    │  │    EKS Cluster (1.28)    │  │     │
    │    │  │  ┌──────────────────┐    │  │     │
    │    │  │  │  PHP Application │    │  │     │
    │    │  │  │   (3 replicas)   │    │  │     │
    │    │  │  └──────────────────┘    │  │     │
    │    │  │  ┌──────────────────┐    │  │     │
    │    │  │  │  Prometheus +    │    │  │     │
    │    │  │  │    Grafana       │    │  │     │
    │    │  │  └──────────────────┘    │  │     │
    │    │  └─────────────────────────┘  │     │
    │    └─────────────────────────────────┘     │
    └────────────────────────────────────────────┘
```

## 📁 Estrutura do Projeto

```
.
├── index.php                    # Aplicação PHP
├── Dockerfile                   # Containerização da aplicação
├── .dockerignore               # Arquivos ignorados no build
├── .github/
│   └── workflows/
│       └── ci.yml              # Pipeline de CI/CD
├── terraform/                   # Infrastructure as Code
│   ├── versions.tf             # Versões do Terraform e providers
│   ├── providers.tf            # Configuração dos providers
│   ├── variables.tf            # Variáveis do Terraform
│   ├── vpc.tf                  # Configuração da VPC
│   ├── eks.tf                  # Configuração do cluster EKS
│   ├── monitoring.tf           # Stack de monitoramento
│   ├── outputs.tf              # Outputs do Terraform
│   └── terraform.tfvars.example # Exemplo de variáveis
├── k8s/                        # Manifestos Kubernetes
│   ├── namespace.yaml          # Namespace da aplicação
│   ├── deployment.yaml         # Deployment e Service
│   ├── configmap.yaml          # Configurações
│   ├── hpa.yaml               # Horizontal Pod Autoscaler
│   └── pod-disruption-budget.yaml # PDB para alta disponibilidade
└── README.md                   # Documentação
```

## 🐳 Etapa 1: Containerização

### Decisões de Design do Dockerfile

O `Dockerfile` foi desenvolvido seguindo as melhores práticas de segurança e otimização:

#### 1. **Multi-Stage Build**
Utilizamos um build em duas etapas para separar as fases de build e produção, resultando em uma imagem final mais enxuta e segura.

#### 2. **Imagem Base Oficial**
```dockerfile
FROM php:8.2-apache
```
- Escolhida a versão PHP 8.2 (latest stable)
- Variante Apache incluída para simplificar o deployment
- Imagem oficial da Docker Library garante atualizações de segurança

#### 3. **Usuário Não-Root**
```dockerfile
RUN groupadd -r appuser && useradd -r -g appuser -u 1000 -s /sbin/nologin appuser
USER appuser
```
- Execução como usuário não-privilegiado (`appuser`)
- Minimiza superfície de ataque
- Segue princípio do menor privilégio

#### 4. **Otimizações de Segurança**
- Desabilitação de módulos Apache desnecessários
- Configuração do PHP para produção
- Ocultação de informações de versão (ServerTokens, expose_php)
- Atualização de pacotes de segurança

#### 5. **Health Check**
```dockerfile
HEALTHCHECK --interval=30s --timeout=3s CMD curl -f http://localhost/ || exit 1
```
- Permite que orquestradores (Docker, Kubernetes) monitorem a saúde do container
- Restart automático em caso de falha

### Build e Teste Local

```bash
# Build da imagem
docker build -t php-devops-challenge .

# Executar localmente
docker run -d -p 8080:80 php-devops-challenge

# Testar
curl http://localhost:8080
```

## 🔄 Etapa 2: Pipeline de CI

### Arquitetura do Pipeline

O pipeline de CI/CD foi implementado usando **GitHub Actions** com três jobs principais:

```mermaid
graph LR
    A[Push to main] --> B[Build Job]
    B --> C[Security Scan Job]
    B --> D[Push Job]
    C --> D
```

#### Job 1: Build
1. **Checkout** do código
2. **Setup Docker Buildx** - para builds otimizados
3. **Login** no Docker Hub
4. **Extract Metadata** - geração de tags automáticas
5. **Build** da imagem Docker
6. **Test** - validação da imagem
7. **Upload** da imagem como artifact

#### Job 2: Security Scan
1. **Download** da imagem do job anterior
2. **Trivy Scan** - análise de vulnerabilidades
   - Detecta CVEs em dependências
   - Verifica configurações inseguras
   - Gera relatórios em formato SARIF
3. **Upload** dos resultados para GitHub Security

#### Job 3: Push
1. **Build** final da imagem
2. **Push** para Docker Hub com múltiplas tags:
   - `latest` - branch main
   - `sha-xxxxxxx` - commit SHA
   - Versionamento semântico (se aplicável)
3. **Multi-platform build** - linux/amd64 e linux/arm64

### Análise de Vulnerabilidades

Utilizamos **Trivy** da Aqua Security por ser:
- ✅ Open source e gratuito
- ✅ Rápido e eficiente
- ✅ Integração nativa com GitHub Actions
- ✅ Suporte a múltiplos formatos de output
- ✅ Base de dados de vulnerabilidades atualizada

### Configuração de Secrets

Para o pipeline funcionar, configure os seguintes secrets no GitHub:

```
Settings → Secrets and variables → Actions → New repository secret
```

- `DOCKER_USERNAME`: dantedashkov
- `DOCKER_PASSWORD`: seu Docker Hub access token

## 🏛️ Etapa 3: Infraestrutura como Código

### Escolha de Tecnologia: Amazon EKS

**Justificativa para escolha do EKS:**

| Critério | EKS | ECS/Fargate |
|----------|-----|-------------|
| **Portabilidade** | ✅ Kubernetes é cloud-agnostic | ❌ Locked-in AWS |
| **Ecossistema** | ✅ Vasto ecossistema (Helm, Operators) | ⚠️ Limitado |
| **Controle** | ✅ Controle total sobre clusters | ⚠️ Abstraído |
| **Comunidade** | ✅ Maior comunidade | ⚠️ Menor |
| **Skills** | ✅ Habilidade transferível | ❌ AWS-específico |
| **Complexidade** | ⚠️ Maior curva de aprendizado | ✅ Mais simples |
| **Custo** | ⚠️ $0.10/hora cluster + nodes | ✅ Pay-per-use |

**Conclusão:** EKS foi escolhido por:
1. **Portabilidade** - facilita migração para outras clouds no futuro
2. **Escalabilidade** - melhor para crescimento a longo prazo
3. **Padrão da indústria** - Kubernetes é o padrão de orquestração
4. **Flexibilidade** - suporte completo a Helm charts, operators e todo ecossistema K8s

### Componentes da Infraestrutura

#### 1. VPC (Virtual Private Cloud)
**Arquivo:** `terraform/vpc.tf`

- **CIDR Block:** 10.0.0.0/16
- **Subnets Públicas:** 3 AZs (10.0.101.0/24, 10.0.102.0/24, 10.0.103.0/24)
- **Subnets Privadas:** 3 AZs (10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24)
- **NAT Gateways:** 1 por AZ para alta disponibilidade
- **VPC Endpoints:** S3 e ECR para reduzir custos de data transfer

#### 2. EKS Cluster
**Arquivo:** `terraform/eks.tf`

Características:
- **Versão:** Kubernetes 1.28
- **Node Group:** Managed nodes com auto-scaling
- **Instance Type:** t3.medium (2 vCPUs, 4GB RAM)
- **Capacity:** 2-4 nodes (min-max)
- **Add-ons:**
  - CoreDNS
  - kube-proxy
  - VPC CNI
  - EBS CSI Driver

Segurança:
- **Encryption at rest:** KMS para secrets
- **IRSA:** IAM Roles for Service Accounts
- **Private endpoints:** Acesso seguro ao control plane

#### 3. Monitoring Stack
**Arquivo:** `terraform/monitoring.tf`

- **Prometheus Operator** - coleta de métricas
- **Grafana** - visualização e dashboards
- **AlertManager** - gerenciamento de alertas
- **Node Exporter** - métricas de nodes
- **kube-state-metrics** - métricas do cluster

### Manifestos Kubernetes

#### Deployment (`k8s/deployment.yaml`)
- **Replicas:** 3 para alta disponibilidade
- **Strategy:** RollingUpdate (zero downtime)
- **Probes:** Liveness, Readiness e Startup
- **Resources:** Requests e Limits definidos
- **Security:** Non-root user, read-only filesystem
- **Anti-affinity:** Pods distribuídos em diferentes nodes

#### Service (`k8s/deployment.yaml`)
- **Type:** LoadBalancer (AWS NLB)
- **Health checks:** Configurados para /
- **Session affinity:** ClientIP
- **Cross-zone load balancing:** Habilitado

#### HPA (`k8s/hpa.yaml`)
- **Auto-scaling:** 2-10 pods
- **Métricas:** CPU (70%) e Memory (80%)
- **Behaviors:** Scale-up rápido, scale-down gradual

### Deploy da Infraestrutura

```bash
# 1. Inicializar Terraform
cd terraform
terraform init

# 2. Copiar e editar variáveis
cp terraform.tfvars.example terraform.tfvars
vim terraform.tfvars

# 3. Validar configuração
terraform validate

# 4. Planejar mudanças
terraform plan

# 5. Aplicar infraestrutura
terraform apply

# 6. Configurar kubectl
aws eks update-kubeconfig --region us-east-1 --name php-app-cluster

# 7. Verificar cluster
kubectl get nodes

# 8. Deploy da aplicação
kubectl apply -f ../k8s/

# 9. Verificar deployment
kubectl get pods -n php-app
kubectl get svc -n php-app
```

## 📊 Etapa 4: Estratégia de Observabilidade

### Stack de Ferramentas Escolhida

**Prometheus + Grafana + Loki + Jaeger**

#### Por que esta stack?

| Ferramenta | Propósito | Justificativa |
|------------|-----------|---------------|
| **Prometheus** | Métricas | • Padrão de facto para Kubernetes<br>• Pull-based model eficiente<br>• PromQL poderoso para queries<br>• Integração nativa com K8s |
| **Grafana** | Visualização | • Dashboards ricos e customizáveis<br>• Suporte a múltiplas fontes de dados<br>• Alerting integrado<br>• Grande comunidade |
| **Loki** | Logs | • Arquitetura similar ao Prometheus<br>• Eficiente e econômico<br>• Labels indexados (não full-text)<br>• Integração nativa com Grafana |
| **Jaeger** | Tracing | • OpenTelemetry compatible<br>• Distributed tracing<br>• Performance analysis<br>• Identificação de bottlenecks |

### Alternativas Consideradas

- **Datadog** - Rejeitado por custo elevado e vendor lock-in
- **New Relic** - Rejeitado por complexidade e custo
- **ELK Stack** - Rejeitado por overhead operacional (Elasticsearch pesado)
- **CloudWatch** - Rejeitado por lock-in AWS e limitações de query

### As 3 Principais Métricas para Dashboard de Saúde

#### 1. **Taxa de Requisições e Latência (RED Method)**
```promql
# Request Rate
rate(http_requests_total{namespace="php-app"}[5m])

# Error Rate
rate(http_requests_total{namespace="php-app",status=~"5.."}[5m]) /
rate(http_requests_total{namespace="php-app"}[5m])

# Duration (P95 latency)
histogram_quantile(0.95,
  rate(http_request_duration_seconds_bucket{namespace="php-app"}[5m])
)
```

**Justificativa:**
- **Request Rate** - identifica picos de tráfego e padrões de uso
- **Error Rate** - alerta precoce de problemas na aplicação
- **Latency P95** - garante boa experiência do usuário
- Essencial para detectar degradação de serviço

**Alertas:**
- ⚠️ Error rate > 1% por 5 minutos
- ⚠️ P95 latency > 500ms por 5 minutos

#### 2. **Utilização de Recursos (CPU, Memória, Disco)**
```promql
# CPU Usage
rate(container_cpu_usage_seconds_total{namespace="php-app"}[5m]) /
container_spec_cpu_quota

# Memory Usage
container_memory_working_set_bytes{namespace="php-app"} /
container_spec_memory_limit_bytes

# Disk I/O
rate(container_fs_writes_bytes_total{namespace="php-app"}[5m])
```

**Justificativa:**
- Previne OOM kills e CPU throttling
- Dimensionamento correto de recursos
- Identificação de memory leaks
- Planejamento de capacidade

**Alertas:**
- ⚠️ Memory usage > 85%
- ⚠️ CPU usage > 80% por 10 minutos
- 🚨 Pod restart count > 3 em 1 hora

#### 3. **Disponibilidade e Saúde do Serviço**
```promql
# Pod Availability
sum(kube_pod_status_phase{namespace="php-app",phase="Running"}) /
sum(kube_deployment_spec_replicas{namespace="php-app"})

# Health Check Success Rate
sum(rate(probe_success{namespace="php-app"}[5m])) /
sum(rate(probe_duration_seconds_count{namespace="php-app"}[5m]))

# Deployment Status
kube_deployment_status_replicas_available{namespace="php-app"} /
kube_deployment_spec_replicas{namespace="php-app"}
```

**Justificativa:**
- Visibilidade do SLA/SLO
- Detecção de falhas em health checks
- Monitoramento de deployments
- Estado geral do cluster

**Alertas:**
- 🚨 Disponibilidade < 99% por 5 minutos
- 🚨 Menos de 50% dos pods healthy
- ⚠️ Deployment não progredindo por 10 minutos

### Dashboard Proposto

```
┌─────────────────────────────────────────────────────────────┐
│                  PHP Application - Health Dashboard          │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  📊 Request Rate        🔴 Error Rate         ⏱️  P95 Latency │
│  [Graph: 5m rate]      [Graph: % errors]     [Graph: ms]     │
│                                                               │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  💾 CPU Usage          🧠 Memory Usage        💿 Disk I/O     │
│  [Gauge: 65%]          [Gauge: 42%]          [Graph: MB/s]   │
│                                                               │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ✅ Pod Availability    🏥 Health Checks      🚀 Deployments  │
│  [3/3 Running]         [100% success]        [Status: OK]    │
│                                                               │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  📈 Request Volume (24h)                                      │
│  [Time series graph with annotations]                        │
│                                                               │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  🔥 Recent Alerts                                             │
│  [Table: timestamp, severity, message]                       │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

### Implementação

```bash
# 1. Prometheus já está configurado no Terraform
# 2. Acessar Grafana
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80

# 3. Login (admin/admin123)
open http://localhost:3000

# 4. Importar dashboards da comunidade
# - Kubernetes Cluster Monitoring (ID: 7249)
# - Node Exporter Full (ID: 1860)
# - Kubernetes Pods (ID: 6417)

# 5. Criar dashboard customizado com as 3 métricas principais
```

## 🚀 Como Usar

### Pré-requisitos

- AWS CLI configurado
- Terraform >= 1.5.0
- kubectl
- Docker
- Conta no Docker Hub

### 1. Clone o Repositório

```bash
git clone https://github.com/dantedashkov/desafio-devops-leo.git
cd desafio-devops-leo
```

### 2. Configure Secrets do GitHub

```bash
# Navegue até: Settings → Secrets and variables → Actions
# Adicione:
DOCKER_USERNAME=dantedashkov
DOCKER_PASSWORD=<seu-docker-token>
```

### 3. Deploy da Infraestrutura

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edite terraform.tfvars conforme necessário
terraform init
terraform plan
terraform apply
```

### 4. Configure kubectl

```bash
aws eks update-kubeconfig --region us-east-1 --name php-app-cluster
kubectl get nodes
```

### 5. Deploy da Aplicação

```bash
kubectl apply -f k8s/
kubectl get pods -n php-app -w
```

### 6. Acesse a Aplicação

```bash
# Obter URL do LoadBalancer
kubectl get svc -n php-app php-app-service

# Espere o LoadBalancer provisionar (~5 minutos)
# Acesse o EXTERNAL-IP no browser
```

### 7. Acesse o Grafana

```bash
# Port-forward
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80

# Acesse http://localhost:3000
# Login: admin / admin123
```

## 🔄 Implementação de CD

### Como Estender o Pipeline para CD Completo

Atualmente, o pipeline realiza:
1. ✅ Build da imagem
2. ✅ Security scan
3. ✅ Push para Docker Hub

Para implementar **Continuous Deployment** automático, seguir estas etapas:

#### Estratégia 1: GitOps com ArgoCD (Recomendado)

```mermaid
graph LR
    A[Git Push] --> B[GitHub Actions]
    B --> C[Build & Push Image]
    C --> D[Update Manifest Repo]
    D --> E[ArgoCD Detects Change]
    E --> F[Deploy to EKS]
```

**Implementação:**

```bash
# 1. Instalar ArgoCD no cluster
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# 2. Criar repositório separado para manifestos
# desafio-devops-leo-manifests/
#   ├── base/
#   │   └── deployment.yaml
#   └── overlays/
#       ├── staging/
#       └── production/

# 3. Atualizar pipeline (.github/workflows/ci.yml)
```

```yaml
# Adicionar step no job 'push':
- name: Update Kubernetes manifests
  run: |
    git clone https://github.com/dantedashkov/desafio-devops-leo-manifests.git
    cd desafio-devops-leo-manifests

    # Update image tag in deployment
    sed -i "s|image: dantedashkov/php-devops-challenge:.*|image: dantedashkov/php-devops-challenge:${{ github.sha }}|" \
      overlays/production/deployment.yaml

    git config user.name "GitHub Actions"
    git config user.email "actions@github.com"
    git add .
    git commit -m "Update image to ${{ github.sha }}"
    git push
```

**Vantagens:**
- ✅ Git como single source of truth
- ✅ Rollback fácil (git revert)
- ✅ Auditoria completa
- ✅ Sync automático

#### Estratégia 2: kubectl apply direto (Mais simples)

```yaml
# Adicionar ao final do job 'push':
deploy:
  name: Deploy to EKS
  runs-on: ubuntu-latest
  needs: [push]
  if: github.ref == 'refs/heads/main'

  steps:
    - name: Checkout code
      uses: actions/checkout@v4

    - name: Configure AWS credentials
      uses: aws-actions/configure-aws-credentials@v4
      with:
        aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
        aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
        aws-region: us-east-1

    - name: Update kubeconfig
      run: |
        aws eks update-kubeconfig --region us-east-1 --name php-app-cluster

    - name: Deploy to Kubernetes
      run: |
        # Update image tag
        kubectl set image deployment/php-app \
          php-app=dantedashkov/php-devops-challenge:${{ github.sha }} \
          -n php-app

        # Wait for rollout
        kubectl rollout status deployment/php-app -n php-app --timeout=5m

    - name: Verify deployment
      run: |
        kubectl get pods -n php-app
        kubectl get svc -n php-app
```

**Vantagens:**
- ✅ Simples e direto
- ✅ Feedback imediato
- ✅ Menos componentes

**Desvantagens:**
- ❌ Menos controle sobre rollback
- ❌ Menos auditável

#### Estratégia 3: Helm Charts (Mais flexível)

```yaml
deploy:
  name: Deploy with Helm
  runs-on: ubuntu-latest
  needs: [push]

  steps:
    - name: Deploy with Helm
      run: |
        helm upgrade --install php-app ./helm/php-app \
          --namespace php-app \
          --create-namespace \
          --set image.tag=${{ github.sha }} \
          --set image.repository=dantedashkov/php-devops-challenge \
          --wait \
          --timeout 5m
```

### Deployment Strategies

Implementar **Canary Deployment** com Argo Rollouts:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Rollout
metadata:
  name: php-app
spec:
  replicas: 3
  strategy:
    canary:
      steps:
      - setWeight: 20      # 20% traffic to new version
      - pause: {duration: 5m}
      - setWeight: 50      # 50% traffic
      - pause: {duration: 5m}
      - setWeight: 100     # Full rollout

      trafficRouting:
        istio:
          virtualService:
            name: php-app
```

### Recomendação Final

**Para produção, recomendo:**

1. **GitOps com ArgoCD** para CD
2. **Canary deployments** com Argo Rollouts
3. **Automated rollback** baseado em métricas do Prometheus

Isso garante:
- ✅ Zero-downtime deployments
- ✅ Rollback automático em caso de erro
- ✅ Auditoria completa
- ✅ Segregação de ambientes (dev/staging/prod)

## 🎓 Melhorias Futuras

### Segurança
- [ ] Implementar **Pod Security Standards**
- [ ] Adicionar **Network Policies** (Calico/Cilium)
- [ ] Habilitar **AWS GuardDuty** e **Security Hub**
- [ ] Implementar **Secrets management** com AWS Secrets Manager
- [ ] Adicionar **Image signing** com Cosign

### Observabilidade
- [ ] Implementar **distributed tracing** com Jaeger
- [ ] Adicionar **log aggregation** com Loki
- [ ] Configurar **SLI/SLO/SLA** monitoring
- [ ] Implementar **synthetic monitoring**
- [ ] Adicionar **cost monitoring** com Kubecost

### Performance
- [ ] Implementar **CDN** (CloudFront)
- [ ] Adicionar **Redis cache**
- [ ] Configurar **Horizontal Pod Autoscaler** baseado em métricas custom
- [ ] Implementar **Cluster Autoscaler**

### Disaster Recovery
- [ ] Implementar **backup automatizado** com Velero
- [ ] Criar **runbooks** para incidentes
- [ ] Configurar **multi-region deployment**
- [ ] Adicionar **chaos engineering** com Chaos Mesh

### CI/CD
- [ ] Adicionar **smoke tests** pós-deploy
- [ ] Implementar **progressive delivery** com Flagger
- [ ] Adicionar **feature flags** (LaunchDarkly/Unleash)
- [ ] Configurar **automated rollback** baseado em métricas

## 📝 Licença

Este projeto foi desenvolvido como parte de um desafio técnico.

## 👤 Autor

**Leonardo Dias**
- GitHub: [@dantedashkov](https://github.com/dantedashkov)
- Docker Hub: [dantedashkov](https://hub.docker.com/u/dantedashkov)

---

**Desenvolvido com ❤️ para o Desafio DevOps**
