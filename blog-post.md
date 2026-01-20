# 🚨 From Alert to Resolution: How Azure SRE Agent Autonomously Fixed My AKS Cluster and Sent Me a Report

## ⚡ TL;DR

A rogue workload caused memory pressure on my AKS cluster, triggering Azure Monitor alerts. Azure SRE Agent automatically received the incident, investigated the root cause, fixed the issue, and sent me a detailed report via Outlook—all without human intervention.

---

## 🔥 The 3 AM Nightmare (That Never Happened)

Picture this: It's 3 AM. Your pager goes off. An AKS cluster alert fires because pods are crashing and nodes are under memory pressure. You groggily open your laptop, SSH into systems, run `kubectl` commands, and spend the next two hours tracking down a misconfigured deployment that some team pushed yesterday.

**What if I told you this entire scenario can now be handled autonomously?**

With Azure SRE Agent, the incident response workflow becomes:

| 🐢 Old Way | ⚡ New Way |
|-----------|----------|
| Alert wakes you at 3 AM | Alert triggers SRE Agent |
| Manual SSH and kubectl investigation | Autonomous cluster analysis |
| 30+ minutes to identify root cause | Root cause found in minutes |
| Manual remediation with risk of errors | Safe, audited remediation |
| Write post-incident report manually | Detailed Outlook report delivered |
| **You: exhausted** | **You: still sleeping** |

---

## 🎯 The Complete Incident Response Pipeline

Here's what we're building: an end-to-end autonomous incident response system.

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   AKS Cluster   │────▶│  Azure Monitor  │────▶│   SRE Agent     │
│   (Broken)      │     │  Alert Fires    │     │   Investigates  │
└─────────────────┘     └─────────────────┘     └────────┬────────┘
                                                         │
                        ┌─────────────────┐              │
                        │  Outlook Email  │◀─────────────┤
                        │  Report Sent    │              │
                        └─────────────────┘              ▼
                                              ┌─────────────────┐
                                              │   Issue Fixed   │
                                              │   Automatically │
                                              └─────────────────┘
```

---

## 🛠️ Setting Up the Demo Environment

### Prerequisites

Before we start, ensure you have:

- ✅ Azure subscription with Contributor access
- ✅ Azure CLI installed and logged in
- ✅ Azure SRE Agent resource deployed
- ✅ PowerShell 7+ or Bash

### Step 1: Deploy with Azure Developer CLI

```bash
# Clone the sample repository
git clone https://github.com/BandaruDheeraj/aks-alert-to-resolution-sample
cd aks-alert-to-resolution-sample

# Deploy everything with one command
azd up
```

You'll be prompted for:
- **Environment name**: e.g., `sre-demo`
- **Azure location**: e.g., `eastus`
- **Notification email**: Your email for alert notifications

The `azd up` command:
1. Provisions all infrastructure via Bicep
2. Runs `postprovision` hook to configure kubectl and deploy baseline workloads
3. Outputs all resource names and IDs

This creates:

| Resource | Purpose |
|----------|---------|
| **AKS Cluster** | 2-node cluster with sample workloads |
| **Log Analytics** | Container Insights for monitoring |
| **Alert Rules** | Pod crashes, node issues, memory pressure |
| **Action Group** | Triggers SRE Agent on alerts |

---

## 🔗 Configuring the Connectors

### Azure Monitor Connector

The Azure Monitor connector allows SRE Agent to receive alerts as incidents.

1. Open your **Azure SRE Agent** resource in the portal
2. Navigate to **Settings** → **Connectors**
3. Click **Azure Monitor** → **Connect**
4. Create an **Incident Handler**:
   - **Name**: `aks-critical-alerts`
   - **Severity**: Sev1, Sev2
   - **Mode**: Autonomous

> **🔐 Security Note:** SRE Agent uses managed identity to access your Azure resources. No credentials are stored.

### Outlook Connector

The Outlook connector enables SRE Agent to send detailed resolution reports.

1. In **Settings** → **Connectors**, click **Outlook**
2. Click **Sign In** and authenticate with your Microsoft 365 account
3. Grant permissions to send emails on your behalf

> **📧 Pro Tip:** Use a shared mailbox for team-wide visibility of incident reports.

---

## 💥 Injecting the Failure

Now for the fun part—let's break things!

```bash
# Run the post-deploy hook to inject failure
azd hooks run postdeploy
```

This script deploys a **rogue workload** that simulates a real-world incident:

```yaml
# The "memory hog" - a misconfigured third-party integration
apiVersion: apps/v1
kind: Deployment
metadata:
  name: memory-hog
  namespace: rogue-workload
spec:
  replicas: 4
  template:
    spec:
      containers:
      - name: memory-consumer
        image: polinux/stress
        args: ["--vm", "1", "--vm-bytes", "1500M"]
        resources:
          requests:
            memory: "256Mi"     # Lies about its needs!
          limits:
            memory: "2Gi"       # Actually consumes this much
```

### What Goes Wrong

1. **Memory hog pods** start consuming 1.5GB each
2. **Node memory pressure** builds rapidly
3. **Production pods** get evicted due to resource pressure
4. **Crash loop pods** restart continuously
5. **Azure Monitor detects** the anomalies
6. **Alert fires** → **SRE Agent activated**

---

## 🤖 SRE Agent in Action

Within minutes of the alert firing, SRE Agent springs into action. Here's what happens:

### Phase 1: Incident Triage

```
📥 Incident Received: AKS-PodCrashLoop
   Severity: Sev2
   Cluster: sre-demo-aks
   Source: Azure Monitor
   
🔍 Starting autonomous investigation...
```

### Phase 2: Cluster Health Assessment

SRE Agent runs its Kubernetes tools to assess the situation:

| Check | Result | Status |
|-------|--------|--------|
| Node Status | 1 node under memory pressure | ⚠️ Warning |
| Pod Status | 7 pods in CrashLoopBackOff | 🔴 Critical |
| Events | OOMKilled, MemoryPressure | 🔴 Critical |
| Resource Usage | Node memory at 94% | 🔴 Critical |

### Phase 3: Root Cause Analysis

```
🔍 Analyzing resource consumption patterns...

Top Memory Consumers:
  1. rogue-workload/memory-hog-xyz (1.5Gi)
  2. rogue-workload/memory-hog-abc (1.5Gi)
  3. production/web-frontend-123 (120Mi)

🎯 Root Cause Identified:
   Deployment 'memory-hog' in namespace 'rogue-workload' 
   is consuming 6GB+ across 4 pods, far exceeding its 
   requested resources of 256Mi per pod.
```

### Phase 4: Remediation

SRE Agent takes corrective action:

```
🛠️ Executing remediation plan...

1. ✅ Scaling memory-hog to 0 replicas
2. ✅ Deleting crash-loop-app deployment  
3. ✅ Removing failing payment-processor
4. ✅ Cleaning up rogue-workload namespace
5. ✅ Verifying node memory normalized
6. ✅ Confirming production pods recovered
```

### Phase 5: Resolution Report

Finally, SRE Agent sends a detailed report via Outlook:

---

## 📧 The Outlook Report

Here's what arrives in your inbox:

```
Subject: [RESOLVED] AKS Incident - Node Memory Pressure on sre-demo-aks
```

---

**Hi,**

I've completed my investigation and remediation of the AKS cluster incident. Here's my full report:

### 📊 Incident Summary

| Field | Value |
|-------|-------|
| **Cluster** | sre-demo-aks |
| **Issue** | Node memory pressure causing pod evictions |
| **Severity** | Sev1 |
| **Detection Time** | 2026-01-19 03:14:22 UTC |
| **Resolution Time** | 2026-01-19 03:28:45 UTC |
| **Duration** | 14 minutes |
| **Status** | ✅ RESOLVED |

### 🔍 Root Cause Analysis

The cluster experienced severe memory pressure due to a rogue workload deployed in the `rogue-workload` namespace. The deployment `memory-hog` was configured with resource requests of 256Mi per pod but was actually consuming 1.5GB each. With 4 replicas, this consumed 6GB of node memory, leaving insufficient resources for production workloads.

**Contributing Factors:**
- Inaccurate resource requests (256Mi requested vs 1.5GB actual)
- No namespace resource quotas in place
- Missing admission controllers to validate resource configurations

### 🛠️ Actions Taken

1. **Identified** the offending deployment `memory-hog` in `rogue-workload` namespace
2. **Scaled down** the deployment to 0 replicas immediately
3. **Removed** the `crash-loop-app` deployment that was also failing
4. **Deleted** the `payment-processor` deployment from production (was cascading failure)
5. **Verified** node memory dropped from 94% to 45%
6. **Confirmed** all production pods returned to Running state

### 📈 Impact Assessment

| Metric | Before | After |
|--------|--------|-------|
| Node Memory | 94% | 45% |
| Pods Crashing | 7 | 0 |
| Production Availability | 60% | 100% |

### 💡 Recommendations

To prevent similar incidents:

1. **Implement ResourceQuotas** - Limit memory per namespace
   ```yaml
   apiVersion: v1
   kind: ResourceQuota
   metadata:
     name: mem-quota
     namespace: rogue-workload
   spec:
     hard:
       requests.memory: 2Gi
       limits.memory: 4Gi
   ```

2. **Add LimitRanges** - Enforce default resource limits
3. **Review CI/CD pipelines** - Validate resource configs before deployment
4. **Enable Priority Classes** - Protect critical workloads from eviction

### 📎 Related Resources

- [Azure Monitor Alert](https://portal.azure.com/...)
- [Investigation Thread](https://portal.azure.com/...)
- [Kubernetes Best Practices](https://docs.microsoft.com/...)

---

**Best regards,**  
Azure SRE Agent

---

## 🎯 Key Takeaways

**🔔 Azure Monitor Integration**  
SRE Agent receives incidents directly from Azure Monitor alerts, enabling true autonomous response without human intervention.

**🔍 Intelligent Root Cause Analysis**  
The agent doesn't just report symptoms—it identifies the actual root cause by analyzing resource consumption patterns, events, and pod states.

**🛠️ Safe Remediation**  
SRE Agent executes remediation actions with full audit trails. Every action is logged and can be reviewed.

**📧 Stakeholder Communication**  
The Outlook connector enables automatic reporting to stakeholders, reducing the manual burden of post-incident communication.

---

## 🚀 Try It Yourself

Deploy this sample environment and experience autonomous incident response:

```bash
# Clone the sample repository
git clone https://github.com/BandaruDheeraj/aks-alert-to-resolution-sample
cd aks-alert-to-resolution-sample

# Deploy everything with Azure Developer CLI
azd up

# After configuring SRE Agent connectors, inject the failure
azd hooks run postdeploy

# Cleanup when done
azd down
```

📦 **Repository:** [github.com/BandaruDheeraj/aks-alert-to-resolution-sample](https://github.com/BandaruDheeraj/aks-alert-to-resolution-sample)

---

## 📁 Sample Project Structure

This sample uses Azure Developer CLI (azd) for one-command deployment:

```
aks-alert-to-resolution/
├── azure.yaml                      # azd manifest
├── README.md                       # Quick start guide
├── infra/                          # Bicep infrastructure
│   ├── main.bicep                 # Main orchestration
│   ├── main.parameters.json       # Parameters template
│   └── modules/
│       ├── aks.bicep              # AKS cluster with Container Insights
│       ├── log-analytics.bicep    # Log Analytics workspace
│       ├── action-group.bicep     # Alert action group
│       └── alert-rules.bicep      # Azure Monitor alert rules
├── scripts/                        # azd lifecycle hooks
│   ├── postprovision.ps1/.sh      # Deploys baseline K8s workloads
│   └── postdeploy.ps1/.sh         # Injects failure (run manually)
├── blog-post.md                    # This blog post
└── social-posts/                   # Twitter & LinkedIn content
```

### Why Azure Developer CLI?

| Benefit | Description |
|---------|-------------|
| **One command** | `azd up` provisions everything |
| **Idempotent** | Run again to update, won't duplicate resources |
| **Environment isolation** | Multiple environments (dev, prod) from same code |
| **Clean teardown** | `azd down` removes everything |
| **CI/CD ready** | Works in GitHub Actions, Azure DevOps |

---

## 📚 Learn More

- [Azure SRE Agent Documentation](https://docs.microsoft.com/azure/sre-agent)
- [Configuring Azure Monitor Connector](https://docs.microsoft.com/azure/sre-agent/connectors)
- [Building Custom Incident Handlers](https://docs.microsoft.com/azure/sre-agent/handlers)
- [Outlook Connector Setup](https://docs.microsoft.com/azure/sre-agent/outlook)

---

*Have questions or feedback? Drop a comment below or reach out on Twitter!*

#Azure #SREAgent #DevOps #Kubernetes #AKS #IncidentResponse #Automation #CloudOps
