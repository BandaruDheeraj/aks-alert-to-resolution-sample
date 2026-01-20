<#
.SYNOPSIS
    Post-provision script that runs after azd provision completes.

.DESCRIPTION
    Configures kubectl credentials and deploys baseline healthy workloads
    to the AKS cluster after infrastructure is provisioned.
#>

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Post-Provision: Configuring AKS Cluster  " -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Get values from azd environment
$resourceGroup = $env:AZURE_RESOURCE_GROUP
$clusterName = $env:AKS_CLUSTER_NAME

if ([string]::IsNullOrEmpty($resourceGroup) -or [string]::IsNullOrEmpty($clusterName)) {
    Write-Error "Missing required environment variables. Ensure azd provision completed successfully."
    exit 1
}

Write-Host "Resource Group: $resourceGroup" -ForegroundColor Gray
Write-Host "AKS Cluster:    $clusterName" -ForegroundColor Gray
Write-Host ""

# Get AKS credentials
Write-Host "Getting AKS credentials..." -ForegroundColor Yellow
az aks get-credentials `
    --resource-group $resourceGroup `
    --name $clusterName `
    --overwrite-existing `
    --output none

if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to get AKS credentials"
    exit 1
}
Write-Host "✓ kubectl configured for cluster" -ForegroundColor Green

# Deploy baseline healthy workloads
Write-Host ""
Write-Host "Deploying baseline production workloads..." -ForegroundColor Yellow

$healthyDeployment = @"
apiVersion: v1
kind: Namespace
metadata:
  name: production
  labels:
    environment: production
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web-frontend
  namespace: production
  labels:
    app: web-frontend
    tier: frontend
spec:
  replicas: 2
  selector:
    matchLabels:
      app: web-frontend
  template:
    metadata:
      labels:
        app: web-frontend
        tier: frontend
    spec:
      containers:
      - name: nginx
        image: nginx:alpine
        ports:
        - containerPort: 80
        resources:
          requests:
            memory: "64Mi"
            cpu: "100m"
          limits:
            memory: "128Mi"
            cpu: "200m"
        readinessProbe:
          httpGet:
            path: /
            port: 80
          initialDelaySeconds: 5
          periodSeconds: 5
        livenessProbe:
          httpGet:
            path: /
            port: 80
          initialDelaySeconds: 10
          periodSeconds: 10
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api-backend
  namespace: production
  labels:
    app: api-backend
    tier: backend
spec:
  replicas: 2
  selector:
    matchLabels:
      app: api-backend
  template:
    metadata:
      labels:
        app: api-backend
        tier: backend
    spec:
      containers:
      - name: api
        image: nginx:alpine
        ports:
        - containerPort: 8080
        resources:
          requests:
            memory: "64Mi"
            cpu: "100m"
          limits:
            memory: "128Mi"
            cpu: "200m"
---
apiVersion: v1
kind: Service
metadata:
  name: web-frontend
  namespace: production
spec:
  selector:
    app: web-frontend
  ports:
  - port: 80
    targetPort: 80
  type: ClusterIP
---
apiVersion: v1
kind: Service
metadata:
  name: api-backend
  namespace: production
spec:
  selector:
    app: api-backend
  ports:
  - port: 8080
    targetPort: 8080
  type: ClusterIP
"@

$healthyDeployment | kubectl apply -f -

if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to deploy baseline workloads"
    exit 1
}
Write-Host "✓ Baseline workloads deployed" -ForegroundColor Green

# Wait for pods to be ready
Write-Host ""
Write-Host "Waiting for pods to be ready..." -ForegroundColor Yellow
Start-Sleep -Seconds 15

$pods = kubectl get pods -n production --output json | ConvertFrom-Json
$runningPods = ($pods.items | Where-Object { $_.status.phase -eq "Running" }).Count
Write-Host "✓ $runningPods pods running in production namespace" -ForegroundColor Green

Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "  Post-Provision Complete!                 " -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Configure Azure Monitor connector in SRE Agent" -ForegroundColor White
Write-Host "  2. Configure Outlook connector in SRE Agent" -ForegroundColor White
Write-Host "  3. Run 'azd hooks run postdeploy' to inject failure" -ForegroundColor White
Write-Host ""
