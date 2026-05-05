# QDB DevOps Task - AKS Infrastructure Project

## Project Overview

This project demonstrates a complete DevOps infrastructure setup using Terraform, Docker, and Kubernetes on Azure. The application is containerized, deployed to Azure Kubernetes Service (AKS), and integrated with a CI/CD pipeline for automated deployments.

## Architecture

```
Azure Cloud
├── Terraform creates:
│   ├── AKS Cluster (2 nodes)
│   ├── Container Registry (ACR)
│   ├── Key Vault (for secrets)
│   └── Log Analytics (for logging)
│
├── Docker builds and stores app image in ACR
│
├── Kubernetes runs 2 pod replicas with:
│   ├── Health checks
│   ├── Auto-scaling (2-5 replicas)
│   ├── Load balancer (external IP)
│   └── Zero-downtime updates
│
└── Azure DevOps Pipeline automates:
    ├── Build Docker image
    ├── Push to ACR
    └── Deploy to Kubernetes
```

## Project Structure

```
qdb-devops-task/
├── docker/
│   ├── app.js              # Node.js application
│   ├── package.json        # Dependencies
│   └── Dockerfile          # Container configuration
│
├── terraform/
│   ├── main.tf            # Infrastructure code
│   ├── outputs.tf         # Output values
│   └── secret.tfvars      # Sensitive variables
│
├── k8s/
│   ├── namespace.yaml     # Kubernetes namespace
│   ├── deployment.yaml    # App deployment (2 replicas)
│   └── service.yaml       # LoadBalancer service
│
├── pipelines/
│   └── azure-pipelines.yml # CI/CD pipeline
│
└── README.md              # This file
```

## Technologies Used

- **Infrastructure**: Terraform (Azure resources)
- **Containerization**: Docker (multi-stage build)
- **Orchestration**: Kubernetes (AKS)
- **Cloud Platform**: Microsoft Azure
- **CI/CD**: Azure DevOps Pipelines
- **Secrets**: Azure Key Vault
- **Logging**: Azure Log Analytics
- **Runtime**: Node.js v18

## Setup Steps

### Prerequisites
- Azure subscription
- Git
- Terraform
- Docker
- kubectl
- Azure CLI
- PowerShell

### 1. Create Azure Resource Group
```bash
az group create --name qdb-devops-rg --location eastus
```

### 2. Deploy Infrastructure with Terraform
```bash
cd terraform
terraform init
terraform apply -var-file="secret.tfvars"
# Wait ~15 minutes for AKS cluster to be created
```

### 3. Connect kubectl to AKS
```bash
az aks get-credentials --resource-group qdb-devops-rg --name qdb-devops-aks
kubectl get nodes  # Should show 2 Ready nodes
```

![screenshot](docs/screenshots/1.png)

### 4. Build and Push Docker Image
```bash
cd docker
docker build -t qdb-app:v1 .
docker tag qdb-app:v1 qdbacrinja.azurecr.io/qdb-app:v1
docker push qdbacrinja.azurecr.io/qdb-app:v1
```

### 5. Deploy to Kubernetes
```bash
cd k8s
# First, update deployment.yaml with your ACR server name
kubectl apply -f namespace.yaml
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
```

Check pod status:
```bash
kubectl get pods -n qdb-app
# Should show 2 Running pods
```

![screenshot](docs/screenshots/2.png)

### 6. Get External IP
```bash
kubectl get svc -n qdb-app
# Wait 2-3 minutes for EXTERNAL-IP to appear
```

![screenshot](docs/screenshots/3.png)

### 7. Test Application
Open browser and go to: `http://EXTERNAL_IP`

You should see the application with pod information.

![screenshot](docs/screenshots/4.png)

Test health endpoint:
```bash
curl http://EXTERNAL_IP/health
```

![screenshot](docs/screenshots/5.png)

## Key Features

### High Availability
- **2 pod replicas** running simultaneously
- **Pod anti-affinity** spreads pods across different nodes
- **Health checks** detect and restart failed pods
- **Rolling updates** ensure zero downtime

### Security
- Secrets stored in **Azure Key Vault** (never in code)
- **RBAC** controls who can access resources
- **Non-root user** runs the container
- **Managed identities** for secure authentication

### Automation
- **CI/CD Pipeline** builds and deploys automatically on git push
- **Docker multi-stage build** keeps image small (~120MB)
- **Kubernetes HPA** auto-scales from 2-5 pods based on load
- **Health checks** ensure pods stay healthy

### Monitoring
- **Log Analytics** collects all logs
- **Container insights** track performance
- **Logs stored for 30 days** for troubleshooting

## Useful Commands

### View Resources
```bash
kubectl get all -n qdb-app              # See all resources
kubectl get pods -n qdb-app             # See pods
kubectl get svc -n qdb-app              # See services
kubectl get hpa -n qdb-app              # See auto-scaler
```

### View Logs
```bash
kubectl logs -n qdb-app -l app=qdb-app --tail=50  # Last 50 lines
kubectl logs -n qdb-app -f -l app=qdb-app        # Live stream
```

### Check Pod Details
```bash
kubectl describe pod -n qdb-app POD_NAME
kubectl exec -it -n qdb-app POD_NAME -- sh
```

![screenshot](docs/screenshots/6.png)

## CI/CD Pipeline

The Azure DevOps pipeline automates the entire deployment process:

1. **Build Stage** (3-5 minutes)
   - Builds Docker image
   - Tags with build number
   - Pushes to ACR

2. **Deploy Stage** (3-5 minutes)
   - Updates Kubernetes manifests
   - Applies YAML files
   - Verifies pods are healthy

**How to use:**
- Create Azure DevOps service connections (ACR and Kubernetes)
- Create pipeline from `pipelines/azure-pipelines.yml`
- Pipeline runs automatically on every git push to main branch

![screenshot](docs/screenshots/7.png)


## Troubleshooting

### External IP shows `<pending>`
**Wait 2-3 minutes** - Azure takes time to assign IP
```bash
kubectl get svc -n qdb-app -w  # Watch for IP
```

### Pod stuck in `ImagePullBackOff`
**Check image name matches ACR server**
```bash
kubectl describe pod -n qdb-app POD_NAME
# Verify image: qdbacrinja.azurecr.io/qdb-app:v1
```

### kubectl commands don't work
**Re-authenticate with AKS**
```bash
az aks get-credentials --resource-group qdb-devops-rg --name qdb-devops-aks
```

### Can't push Docker image to ACR
**Login to ACR first**
```bash
az acr login --name qdbacrinja
```

## Testing

### Local Testing
```bash
cd docker
docker build -t qdb-app:v1 .
docker run -p 8080:8080 qdb-app:v1
# Open: http://localhost:8080
```

### Kubernetes Testing
```bash
# Verify deployment
kubectl rollout status deployment/qdb-devops-app -n qdb-app

# Check pod logs
kubectl logs -n qdb-app -l app=qdb-app

# Test from within pod
kubectl exec -it POD_NAME -n qdb-app -- curl localhost:8080/health
```

![screenshot](docs/screenshots/8.png)

## Azure Resources Created

| Resource | Name | Purpose |
|----------|------|---------|
| AKS Cluster | qdb-devops-aks | Kubernetes cluster |
| Container Registry | qdbacrinja | Docker image storage |
| Key Vault | qdbkvinja | Secrets storage |
| Log Analytics | qdb-logs-inja | Logging & monitoring |



## How CI/CD Works

```
You push code
    ↓
Git push to main branch
    ↓
Azure DevOps Pipeline triggers automatically
    ↓
Stage 1: Build Docker image (3-5 min)
    ├─ Build from Dockerfile
    ├─ Tag with build number
    └─ Push to ACR
    ↓
Stage 2: Deploy to AKS (3-5 min)
    ├─ Update image in Kubernetes manifests
    ├─ Apply YAML files
    ├─ Wait for pods to be healthy
    └─ Done! New version is live
    ↓
Total: ~10 minutes with zero downtime
```

## Production Improvements

For production, consider adding:
- Helm Charts for templating
- GitOps with ArgoCD
- Network Policies for security
- Pod Security Policies
- Multi-region failover
- Better monitoring with Prometheus
- SSL/TLS certificates

## Next Steps

1. Modify the app.js to add your own features
2. Commit and push to git
3. Pipeline automatically builds and deploys
4. Check external IP to see your changes live

## References

- [Terraform Documentation](https://www.terraform.io/docs)
- [Kubernetes Official Docs](https://kubernetes.io/docs/)
- [Azure DevOps Pipelines](https://learn.microsoft.com/en-us/azure/devops/pipelines/)
- [Docker Best Practices](https://docs.docker.com/develop/dev-best-practices/)

## Screenshots

[SCREENSHOT 1: kubectl get nodes - showing 2 ready nodes]

[SCREENSHOT 2: kubectl get pods -n qdb-app - showing 2 running pods]

[SCREENSHOT 3: kubectl get svc -n qdb-app - showing external IP assigned]

[SCREENSHOT 4: Browser showing QDB DevOps Application" page with pod info]

[SCREENSHOT 5: Health check endpoint response (JSON with status healthy)]

[SCREENSHOT 6: kubectl logs output showing "Server running on port 8080"]

[SCREENSHOT 7: Azure DevOps Pipeline showing successful build and deploy stages]

[SCREENSHOT 8: Azure Portal showing all created resources in resource group]

---

**Last Updated**: 05 Jan 2026  
**Status**: Working and Tested  
**All files are in the repository** - Ready to review and deploy