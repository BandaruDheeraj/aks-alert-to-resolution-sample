#!/bin/bash
set -e

echo ""
echo "============================================"
echo "  Post-Provision: Configuring AKS Cluster  "
echo "============================================"
echo ""

# Get values from azd environment
RESOURCE_GROUP="${AZURE_RESOURCE_GROUP}"
CLUSTER_NAME="${AKS_CLUSTER_NAME}"

if [ -z "$RESOURCE_GROUP" ] || [ -z "$CLUSTER_NAME" ]; then
    echo "Error: Missing required environment variables. Ensure azd provision completed successfully."
    exit 1
fi

echo "Resource Group: $RESOURCE_GROUP"
echo "AKS Cluster:    $CLUSTER_NAME"
echo ""

# Get AKS credentials
echo "Getting AKS credentials..."
az aks get-credentials \
    --resource-group "$RESOURCE_GROUP" \
    --name "$CLUSTER_NAME" \
    --overwrite-existing \
    --output none

echo "✓ kubectl configured for cluster"

# Deploy baseline healthy workloads
echo ""
echo "Deploying baseline production workloads..."

cat <<EOF | kubectl apply -f -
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
EOF

echo "✓ Baseline workloads deployed"

# Wait for pods to be ready
echo ""
echo "Waiting for pods to be ready..."
sleep 15

RUNNING_PODS=$(kubectl get pods -n production -o json | jq '.items | map(select(.status.phase == "Running")) | length')
echo "✓ $RUNNING_PODS pods running in production namespace"

echo ""
echo "============================================"
echo "  Post-Provision Complete!                 "
echo "============================================"
echo ""
echo "Next steps:"
echo "  1. Configure Azure Monitor connector in SRE Agent"
echo "  2. Configure Outlook connector in SRE Agent"
echo "  3. Run 'azd hooks run postdeploy' to inject failure"
echo ""
