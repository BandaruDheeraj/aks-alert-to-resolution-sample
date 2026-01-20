@description('Name of the AKS cluster for alert queries')
param clusterName string

@description('Log Analytics workspace ID for alert scope')
param logAnalyticsWorkspaceId string

@description('Action group ID for alert notifications')
param actionGroupId string

@description('Tags for the resources')
param tags object = {}

// Alert 1: Pod Crash Loop Detection
resource podCrashLoopAlert 'Microsoft.Insights/scheduledQueryRules@2023-03-15-preview' = {
  name: 'AKS-PodCrashLoop'
  location: resourceGroup().location
  tags: tags
  properties: {
    displayName: 'AKS Pod Crash Loop Detected'
    description: 'Alert when pods have restarted more than 5 times in 10 minutes'
    severity: 2
    enabled: true
    evaluationFrequency: 'PT5M'
    windowSize: 'PT10M'
    scopes: [
      logAnalyticsWorkspaceId
    ]
    criteria: {
      allOf: [
        {
          query: '''
            let threshold = 5;
            KubePodInventory
            | where ClusterName == "${clusterName}"
            | where ContainerRestartCount > threshold
            | summarize RestartCount = max(ContainerRestartCount) by Name, Namespace, ClusterName, TimeGenerated
            | where RestartCount > threshold
          '''
          timeAggregation: 'Count'
          operator: 'GreaterThan'
          threshold: 0
          failingPeriods: {
            numberOfEvaluationPeriods: 1
            minFailingPeriodsToAlert: 1
          }
        }
      ]
    }
    actions: {
      actionGroups: [
        actionGroupId
      ]
    }
  }
}

// Alert 2: Node Not Ready
resource nodeNotReadyAlert 'Microsoft.Insights/scheduledQueryRules@2023-03-15-preview' = {
  name: 'AKS-NodeNotReady'
  location: resourceGroup().location
  tags: tags
  properties: {
    displayName: 'AKS Node Not Ready'
    description: 'Alert when AKS nodes are not in Ready state'
    severity: 1
    enabled: true
    evaluationFrequency: 'PT1M'
    windowSize: 'PT5M'
    scopes: [
      logAnalyticsWorkspaceId
    ]
    criteria: {
      allOf: [
        {
          query: '''
            KubeNodeInventory
            | where ClusterName == "${clusterName}"
            | where Status != "Ready"
            | summarize count() by Computer, Status, ClusterName, TimeGenerated
            | where count_ > 0
          '''
          timeAggregation: 'Count'
          operator: 'GreaterThan'
          threshold: 0
          failingPeriods: {
            numberOfEvaluationPeriods: 1
            minFailingPeriodsToAlert: 1
          }
        }
      ]
    }
    actions: {
      actionGroups: [
        actionGroupId
      ]
    }
  }
}

// Alert 3: High Memory Pressure
resource highMemoryAlert 'Microsoft.Insights/scheduledQueryRules@2023-03-15-preview' = {
  name: 'AKS-HighMemoryPressure'
  location: resourceGroup().location
  tags: tags
  properties: {
    displayName: 'AKS High Memory Pressure'
    description: 'Alert when node memory usage is critically high'
    severity: 2
    enabled: true
    evaluationFrequency: 'PT5M'
    windowSize: 'PT10M'
    scopes: [
      logAnalyticsWorkspaceId
    ]
    criteria: {
      allOf: [
        {
          query: '''
            Perf
            | where ObjectName == "K8SNode" and CounterName == "memoryRssBytes"
            | summarize AvgMemory = avg(CounterValue) by Computer, TimeGenerated
            | where AvgMemory > 3000000000
          '''
          timeAggregation: 'Count'
          operator: 'GreaterThan'
          threshold: 0
          failingPeriods: {
            numberOfEvaluationPeriods: 1
            minFailingPeriodsToAlert: 1
          }
        }
      ]
    }
    actions: {
      actionGroups: [
        actionGroupId
      ]
    }
  }
}

output podCrashLoopAlertId string = podCrashLoopAlert.id
output nodeNotReadyAlertId string = nodeNotReadyAlert.id
output highMemoryAlertId string = highMemoryAlert.id
