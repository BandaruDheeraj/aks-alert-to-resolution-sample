# AKS Alert to Resolution with Outlook Notification

End-to-end sample demonstrating Azure SRE Agent's autonomous incident response workflow:
**Azure Alert → SRE Agent Investigation → Root Cause Analysis → Remediation → Outlook Report**

## 🎯 Scenario Overview

This sample creates a complete incident response scenario where:

1. **A broken AKS cluster** is deployed with a failing critical workload
2. **Azure Monitor Alert** detects the issue and fires automatically
3. **SRE Agent receives the incident** via the configured Azure Monitor connector
4. **Autonomous investigation** identifies the root cause (node resource pressure)
5. **Remediation actions** are executed to fix the issue
6. **Detailed report** is sent to stakeholders via Outlook connector

## 📋 Prerequisites

- Azure subscription with Contributor access
- [Azure Developer CLI (azd)](https://learn.microsoft.com/azure/developer/azure-developer-cli/install-azd) installed
- Azure CLI installed and logged in (`az login`)
- Azure SRE Agent resource deployed with:
  - **Azure Monitor connector** configured for incident triggers
  - **Outlook connector** configured for email notifications
- kubectl installed

## 🚀 Quick Start

### Step 1: Deploy with Azure Developer CLI

```bash
# Clone the sample repository
git clone https://github.com/BandaruDheeraj/aks-alert-to-resolution-sample
cd aks-alert-to-resolution-sample

# Initialize and deploy with a single command
azd up
```

You'll be prompted for:
- **Environment name**: e.g., `sre-demo`
- **Azure location**: e.g., `eastus`
- **Notification email**: Your email for alert notifications

This creates:
- AKS cluster with 2 nodes
- Log Analytics workspace with Container Insights
- Azure Monitor alert rules for:
  - Pod crash loops
  - Node not ready
  - High memory pressure
- Action group configured to trigger SRE Agent

### Step 2: Configure SRE Agent Connectors

Before injecting the failure, ensure your SRE Agent has:

1. **Azure Monitor Connector**: Settings → Connectors → Azure Monitor
   - Enable the connector
   - Configure incident handler for severity-based triggers

2. **Outlook Connector**: Settings → Connectors → Outlook
   - Sign in with your Microsoft 365 account
   - Grant permissions to send emails

### Step 3: Inject the Failure

```bash
# Run the post-deploy hook to inject failure
azd hooks run postdeploy
```

The script deploys a "rogue" workload that:
- Consumes excessive memory on nodes
- Causes OOMKilled pods
- Triggers node NotReady conditions
- Fires the Azure Monitor alert

### Step 4: Watch SRE Agent in Action

1. Open **Azure SRE Agent** in the portal
2. Navigate to **Investigations** tab
3. Watch as a new incident appears (triggered by Azure Monitor)
4. Observe the autonomous investigation:
   - Cluster health assessment
   - Node resource analysis
   - Pod status evaluation
   - Root cause identification
   - Remediation execution
5. Check your **Outlook inbox** for the detailed resolution report

### Step 5: Cleanup

```bash
# Remove all resources
azd down
```

## 📁 Project Structure

```
aks-alert-to-resolution/
├── azure.yaml                 # azd manifest
├── README.md                  # This file
├── .gitignore                 # Git ignore patterns
├── infra/                     # Bicep infrastructure
│   ├── main.bicep            # Main orchestration
│   ├── main.parameters.json  # Parameters template
│   ├── abbreviations.json    # Resource naming abbreviations
│   └── modules/              # Modular Bicep files
│       ├── aks.bicep         # AKS cluster
│       ├── log-analytics.bicep # Log Analytics workspace
│       ├── action-group.bicep  # Alert action group
│       └── alert-rules.bicep   # Azure Monitor alerts
├── scripts/                   # Deployment hooks
│   ├── postprovision.ps1     # Deploys baseline workloads
│   ├── postprovision.sh      # POSIX version
│   ├── postdeploy.ps1        # Injects failure (manual)
│   └── postdeploy.sh         # POSIX version
├── blog-post.md              # Tech Community blog post
├── blog-post-original.md     # Clean markdown version
└── social-posts/             # Social media content
    ├── twitter.txt
    └── linkedin.txt
```

## 🔔 Alert Configuration

The sample creates these Azure Monitor alerts:

| Alert Name | Condition | Severity |
|------------|-----------|----------|
| `AKS-PodCrashLoop` | Pod restart count > 5 in 10 min | Sev2 |
| `AKS-NodeNotReady` | Node condition = NotReady | Sev1 |
| `AKS-HighMemoryPressure` | Node memory > 90% | Sev2 |

## 📧 Expected Outlook Report

When SRE Agent resolves the issue, it sends an email like:

```
Subject: [RESOLVED] AKS Incident - Node Memory Pressure on sre-demo-aks

Hi,

I've completed my investigation of the AKS cluster incident. Here's my report:

## Incident Summary
- **Cluster**: sre-demo-aks
- **Issue**: Node memory pressure causing pod evictions
- **Severity**: Sev1
- **Duration**: ~15 minutes
- **Status**: RESOLVED

## Root Cause Analysis
The cluster nodes experienced memory pressure due to a rogue workload 
consuming excessive resources without proper limits...

## Actions Taken
1. Identified the offending deployment 'memory-hog'
2. Scaled down the deployment to 0 replicas
3. Verified node memory normalized
4. Confirmed healthy pods recovered

## Recommendations
- Implement resource quotas for namespaces
- Add LimitRange to enforce default limits
- Review workload resource requests

Best regards,
Azure SRE Agent
```

## 💰 Estimated Costs

| Resource | Approximate Cost | Notes |
|----------|------------------|-------|
| AKS Cluster (2 nodes) | ~$3.50/hour | Standard_D2s_v3 nodes |
| Log Analytics | ~$0.10/hour | Data ingestion fees |
| Alert Rules | Free | First 100 rules free |

> ⚠️ **Cost Warning**: Delete resources when done to avoid charges.

## 🔧 Troubleshooting

### Alert not triggering SRE Agent?

1. Verify Azure Monitor connector is connected in SRE Agent settings
2. Check the action group is configured correctly
3. Ensure incident handler matches the alert severity

### Outlook email not received?

1. Verify Outlook connector is connected in SRE Agent settings
2. Check your spam folder
3. Verify the email address in the script

### Pods not entering failure state?

1. Increase the memory consumption in inject-failure.ps1
2. Check node capacity: `kubectl describe nodes`
3. View events: `kubectl get events --sort-by='.lastTimestamp'`

## 📚 Related Resources

- [Azure SRE Agent Documentation](../../docs/)
- [Azure Monitor Connector Guide](../data-connectors.md)
- [Building Custom Incident Handlers](../build-custom-subagent.md)
