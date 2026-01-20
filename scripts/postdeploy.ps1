<#
.SYNOPSIS
    Post-deploy script that injects failure into the AKS cluster.

.DESCRIPTION
    Deploys rogue workloads that cause memory pressure and pod failures,
    triggering Azure Monitor alerts for SRE Agent to investigate.

.NOTES
    Run manually with: azd hooks run postdeploy
#>

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "============================================" -ForegroundColor Red
Write-Host "  Injecting Failure: Memory Pressure       " -ForegroundColor Red
Write-Host "============================================" -ForegroundColor Red
Write-Host ""
Write-Host "This will deploy rogue workloads causing:" -ForegroundColor Yellow
Write-Host "  • High memory consumption on nodes" -ForegroundColor White
Write-Host "  • OOMKilled pods in production namespace" -ForegroundColor White
Write-Host "  • Azure Monitor alert triggers" -ForegroundColor White
Write-Host ""

# Get values from azd environment
$resourceGroup = $env:AZURE_RESOURCE_GROUP
$clusterName = $env:AKS_CLUSTER_NAME

if ([string]::IsNullOrEmpty($resourceGroup) -or [string]::IsNullOrEmpty($clusterName)) {
    Write-Error "Missing required environment variables. Ensure azd provision completed successfully."
    exit 1
}

# Ensure kubectl is configured
Write-Host "Configuring kubectl..." -ForegroundColor Yellow
az aks get-credentials `
    --resource-group $resourceGroup `
    --name $clusterName `
    --overwrite-existing `
    --output none

Write-Host "✓ Connected to cluster: $clusterName" -ForegroundColor Green
Write-Host ""

# Show current state
Write-Host "Current cluster state:" -ForegroundColor Cyan
kubectl get nodes
Write-Host ""

# Confirm injection
$confirm = Read-Host "Inject failure? This will disrupt the cluster. (y/n)"
if ($confirm -ne "y" -and $confirm -ne "Y") {
    Write-Host "Injection cancelled." -ForegroundColor Yellow
    exit 0
}

Write-Host ""
Write-Host "Deploying rogue workloads..." -ForegroundColor Yellow

# Create rogue namespace and workloads
$rogueWorkloads = @"
apiVersion: v1
kind: Namespace
metadata:
  name: rogue-workload
  labels:
    environment: test
    injected: "true"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: memory-hog
  namespace: rogue-workload
  labels:
    app: memory-hog
    scenario: failure-injection
    team: external-vendor
  annotations:
    description: "Simulates a poorly configured third-party integration"
spec:
  replicas: 4
  selector:
    matchLabels:
      app: memory-hog
  template:
    metadata:
      labels:
        app: memory-hog
        scenario: failure-injection
    spec:
      containers:
      - name: memory-consumer
        image: polinux/stress
        command: ["stress"]
        args: ["--vm", "1", "--vm-bytes", "1500M", "--vm-hang", "1"]
        resources:
          requests:
            memory: "256Mi"
            cpu: "100m"
          limits:
            memory: "2Gi"
            cpu: "500m"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: crash-loop-app
  namespace: rogue-workload
  labels:
    app: crash-loop-app
    scenario: failure-injection
spec:
  replicas: 3
  selector:
    matchLabels:
      app: crash-loop-app
  template:
    metadata:
      labels:
        app: crash-loop-app
        scenario: failure-injection
    spec:
      containers:
      - name: crasher
        image: busybox
        command: ["/bin/sh", "-c"]
        args:
        - |
          echo "Starting application..."
          sleep 5
          echo "Error: Database connection failed!"
          exit 1
        resources:
          requests:
            memory: "32Mi"
            cpu: "50m"
          limits:
            memory: "64Mi"
            cpu: "100m"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: payment-processor
  namespace: production
  labels:
    app: payment-processor
    tier: critical
    team: payments
spec:
  replicas: 2
  selector:
    matchLabels:
      app: payment-processor
  template:
    metadata:
      labels:
        app: payment-processor
        tier: critical
    spec:
      containers:
      - name: processor
        image: busybox
        command: ["/bin/sh", "-c"]
        args:
        - |
          echo "Payment processor starting..."
          echo "Connecting to payment gateway..."
          sleep 3
          echo "ERROR: Out of memory while processing transactions!"
          exit 137
        resources:
          requests:
            memory: "512Mi"
            cpu: "200m"
          limits:
            memory: "1Gi"
            cpu: "500m"
"@

$rogueWorkloads | kubectl apply -f -

Write-Host "✓ Rogue workloads deployed" -ForegroundColor Green
Write-Host ""

# Wait for failures to manifest
Write-Host "Waiting for failures to manifest..." -ForegroundColor Yellow
$countdown = 30
for ($i = $countdown; $i -gt 0; $i--) {
    Write-Host "`rWaiting... $i seconds remaining " -NoNewline -ForegroundColor Gray
    Start-Sleep -Seconds 1
}
Write-Host ""
Write-Host ""

# Show status
Write-Host "============================================" -ForegroundColor Red
Write-Host "  Failure Injection Complete!              " -ForegroundColor Red  
Write-Host "============================================" -ForegroundColor Red
Write-Host ""

Write-Host "Current pod status:" -ForegroundColor Cyan
Write-Host ""
Write-Host "Rogue workload namespace:" -ForegroundColor Gray
kubectl get pods -n rogue-workload
Write-Host ""
Write-Host "Production namespace:" -ForegroundColor Gray
kubectl get pods -n production
Write-Host ""

Write-Host "Azure Monitor alerts will fire within 5-10 minutes." -ForegroundColor Yellow
Write-Host ""
Write-Host "What to expect:" -ForegroundColor Cyan
Write-Host "  1. Azure Monitor detects the pod crashes and memory pressure" -ForegroundColor White
Write-Host "  2. Alert fires and triggers the SRE Agent action group" -ForegroundColor White
Write-Host "  3. SRE Agent receives the incident and starts investigation" -ForegroundColor White
Write-Host "  4. Agent identifies root cause (rogue workload)" -ForegroundColor White
Write-Host "  5. Agent recommends/executes remediation" -ForegroundColor White
Write-Host "  6. Agent sends detailed report via Outlook" -ForegroundColor White
Write-Host ""
Write-Host "Open Azure SRE Agent in the portal to watch the investigation!" -ForegroundColor Green
