#!/bin/bash
set -e

echo ""
echo "============================================"
echo "  Injecting Failure: Memory Pressure       "
echo "============================================"
echo ""
echo "This will deploy rogue workloads causing:"
echo "  • High memory consumption on nodes"
echo "  • OOMKilled pods in production namespace"
echo "  • Azure Monitor alert triggers"
echo ""

# Get values from azd environment
RESOURCE_GROUP="${AZURE_RESOURCE_GROUP}"
CLUSTER_NAME="${AKS_CLUSTER_NAME}"

if [ -z "$RESOURCE_GROUP" ] || [ -z "$CLUSTER_NAME" ]; then
    echo "Error: Missing required environment variables."
    exit 1
fi

# Ensure kubectl is configured
echo "Configuring kubectl..."
az aks get-credentials \
    --resource-group "$RESOURCE_GROUP" \
    --name "$CLUSTER_NAME" \
    --overwrite-existing \
    --output none

echo "✓ Connected to cluster: $CLUSTER_NAME"
echo ""

# Show current state
echo "Current cluster state:"
kubectl get nodes
echo ""

echo "Deploying rogue workloads..."

cat <<EOF | kubectl apply -f -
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
spec:
  replicas: 4
  selector:
    matchLabels:
      app: memory-hog
  template:
    metadata:
      labels:
        app: memory-hog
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
spec:
  replicas: 3
  selector:
    matchLabels:
      app: crash-loop-app
  template:
    metadata:
      labels:
        app: crash-loop-app
    spec:
      containers:
      - name: crasher
        image: busybox
        command: ["/bin/sh", "-c", "echo Starting...; sleep 5; echo Error!; exit 1"]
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
spec:
  replicas: 2
  selector:
    matchLabels:
      app: payment-processor
  template:
    metadata:
      labels:
        app: payment-processor
    spec:
      containers:
      - name: processor
        image: busybox
        command: ["/bin/sh", "-c", "echo Starting...; sleep 3; exit 137"]
        resources:
          requests:
            memory: "512Mi"
            cpu: "200m"
          limits:
            memory: "1Gi"
            cpu: "500m"
EOF

echo "✓ Rogue workloads deployed"
echo ""

# Wait for failures
echo "Waiting for failures to manifest..."
sleep 30

echo ""
echo "============================================"
echo "  Failure Injection Complete!              "
echo "============================================"
echo ""
echo "Rogue workload pods:"
kubectl get pods -n rogue-workload
echo ""
echo "Production pods:"
kubectl get pods -n production
echo ""
echo "Azure Monitor alerts will fire within 5-10 minutes."
echo "Open Azure SRE Agent in the portal to watch the investigation!"
