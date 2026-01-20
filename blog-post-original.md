# From Alert to Resolution: How Azure SRE Agent Autonomously Fixed My AKS Cluster and Sent Me a Report

## TL;DR

A rogue workload caused memory pressure on my AKS cluster, triggering Azure Monitor alerts. Azure SRE Agent automatically received the incident, investigated the root cause, fixed the issue, and sent me a detailed report via Outlook—all without human intervention.

## The Problem: Incident Response is Exhausting

Picture this: It's 3 AM. Your pager goes off. An AKS cluster alert fires because pods are crashing and nodes are under memory pressure. You groggily open your laptop, SSH into systems, run kubectl commands, and spend the next two hours tracking down a misconfigured deployment.

What if this entire scenario could be handled autonomously?

With Azure SRE Agent, the incident response workflow transforms:

**Old Way:**
- Alert wakes you at 3 AM
- Manual SSH and kubectl investigation
- 30+ minutes to identify root cause
- Manual remediation with risk of errors
- Write post-incident report manually

**New Way:**
- Alert triggers SRE Agent automatically
- Autonomous cluster analysis
- Root cause found in minutes
- Safe, audited remediation
- Detailed Outlook report delivered to your inbox

## The Complete Incident Response Pipeline

Here's what we're building: an end-to-end autonomous incident response system.

1. AKS Cluster experiences an issue
2. Azure Monitor Alert fires
3. SRE Agent receives the incident
4. SRE Agent investigates and identifies root cause
5. SRE Agent executes remediation
6. SRE Agent sends detailed report via Outlook

## Setting Up the Demo Environment

### Prerequisites

Before we start, ensure you have:

- Azure subscription with Contributor access
- Azure CLI installed and logged in
- Azure SRE Agent resource deployed
- PowerShell 7+ or Bash

### Step 1: Deploy the AKS Cluster with Monitoring

```powershell
# Clone the sample repository
git clone https://github.com/Azure/sre-agent-samples
cd sre-agent-samples/aks-alert-to-resolution

# Deploy everything with one command
./deploy-sample.ps1 -ResourceGroup "sre-demo" -YourEmail "you@company.com"
```

This creates:

- AKS Cluster: 2-node cluster with sample workloads
- Log Analytics: Container Insights for monitoring
- Alert Rules: Pod crashes, node issues, memory pressure
- Action Group: Triggers SRE Agent on alerts

## Configuring the Connectors

### Azure Monitor Connector

The Azure Monitor connector allows SRE Agent to receive alerts as incidents.

1. Open your Azure SRE Agent resource in the portal
2. Navigate to Settings → Connectors
3. Click Azure Monitor → Connect
4. Create an Incident Handler:
   - Name: aks-critical-alerts
   - Severity: Sev1, Sev2
   - Mode: Autonomous

SRE Agent uses managed identity to access your Azure resources. No credentials are stored.

### Outlook Connector

The Outlook connector enables SRE Agent to send detailed resolution reports.

1. In Settings → Connectors, click Outlook
2. Click Sign In and authenticate with your Microsoft 365 account
3. Grant permissions to send emails on your behalf

Pro Tip: Use a shared mailbox for team-wide visibility of incident reports.

## Injecting the Failure

Now for the fun part—let's break things!

```powershell
./inject-failure.ps1 -ResourceGroup "sre-demo"
```

This script deploys a rogue workload that simulates a real-world incident. The "memory hog" deployment requests only 256Mi of memory but actually consumes 1.5GB per pod. With 4 replicas, this quickly exhausts node memory.

### What Goes Wrong

1. Memory hog pods start consuming 1.5GB each
2. Node memory pressure builds rapidly
3. Production pods get evicted due to resource pressure
4. Crash loop pods restart continuously
5. Azure Monitor detects the anomalies
6. Alert fires and SRE Agent is activated

## SRE Agent in Action

Within minutes of the alert firing, SRE Agent springs into action.

### Phase 1: Incident Triage

SRE Agent receives the incident from Azure Monitor with severity and cluster information.

### Phase 2: Cluster Health Assessment

SRE Agent runs its Kubernetes tools to assess the situation:

- Node Status: 1 node under memory pressure (Warning)
- Pod Status: 7 pods in CrashLoopBackOff (Critical)
- Events: OOMKilled, MemoryPressure (Critical)
- Resource Usage: Node memory at 94% (Critical)

### Phase 3: Root Cause Analysis

SRE Agent analyzes resource consumption patterns and identifies that the deployment 'memory-hog' in namespace 'rogue-workload' is consuming 6GB+ across 4 pods, far exceeding its requested resources.

### Phase 4: Remediation

SRE Agent takes corrective action:

1. Scaling memory-hog to 0 replicas
2. Deleting crash-loop-app deployment
3. Removing failing payment-processor
4. Cleaning up rogue-workload namespace
5. Verifying node memory normalized
6. Confirming production pods recovered

### Phase 5: Resolution Report

Finally, SRE Agent sends a detailed report via Outlook.

## The Outlook Report

Here's what arrives in your inbox:

Subject: [RESOLVED] AKS Incident - Node Memory Pressure on sre-demo-aks

The report includes:

**Incident Summary**
- Cluster: sre-demo-aks
- Issue: Node memory pressure causing pod evictions
- Severity: Sev1
- Duration: 14 minutes
- Status: RESOLVED

**Root Cause Analysis**
The cluster experienced severe memory pressure due to a rogue workload deployed in the rogue-workload namespace. The deployment memory-hog was configured with resource requests of 256Mi per pod but was actually consuming 1.5GB each.

**Actions Taken**
1. Identified the offending deployment
2. Scaled down the deployment to 0 replicas
3. Removed the crash-loop-app deployment
4. Deleted the payment-processor deployment from production
5. Verified node memory dropped from 94% to 45%
6. Confirmed all production pods returned to Running state

**Recommendations**
- Implement ResourceQuotas to limit memory per namespace
- Add LimitRanges to enforce default resource limits
- Review CI/CD pipelines to validate resource configs before deployment
- Enable Priority Classes to protect critical workloads from eviction

## Key Takeaways

**Azure Monitor Integration**
SRE Agent receives incidents directly from Azure Monitor alerts, enabling true autonomous response without human intervention.

**Intelligent Root Cause Analysis**
The agent doesn't just report symptoms—it identifies the actual root cause by analyzing resource consumption patterns, events, and pod states.

**Safe Remediation**
SRE Agent executes remediation actions with full audit trails. Every action is logged and can be reviewed.

**Stakeholder Communication**
The Outlook connector enables automatic reporting to stakeholders, reducing the manual burden of post-incident communication.

## Try It Yourself

Deploy this sample environment and experience autonomous incident response:

```bash
# Clone the sample repository
git clone https://github.com/Azure/sre-agent-samples
cd sre-agent-samples/aks-alert-to-resolution

# Deploy everything
./deploy-sample.ps1 -ResourceGroup "sre-demo" -YourEmail "you@company.com"

# Break things and watch SRE Agent fix them
./inject-failure.ps1 -ResourceGroup "sre-demo"

# Cleanup when done
./cleanup.ps1 -ResourceGroup "sre-demo"
```

Repository: https://github.com/Azure/sre-agent-samples

## Learn More

- Azure SRE Agent Documentation
- Configuring Azure Monitor Connector
- Building Custom Incident Handlers
- Outlook Connector Setup

Have questions or feedback? Drop a comment below!
