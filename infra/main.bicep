targetScope = 'subscription'

@minLength(1)
@maxLength(64)
@description('Name of the environment (used for resource naming)')
param environmentName string

@minLength(1)
@description('Primary location for all resources')
param location string

@description('Email address for alert notifications and Outlook reports')
param notificationEmail string = ''

@description('Name of the AKS cluster')
param clusterName string = ''

@description('Number of nodes in the AKS cluster')
@minValue(1)
@maxValue(10)
param nodeCount int = 2

@description('VM size for AKS nodes')
param nodeVmSize string = 'Standard_D2s_v3'

// Generate unique suffix for resources
var abbrs = loadJsonContent('./abbreviations.json')
var resourceToken = toLower(uniqueString(subscription().id, environmentName, location))
var tags = {
  'azd-env-name': environmentName
  purpose: 'sre-agent-demo'
  scenario: 'aks-alert-to-resolution'
}

// Resource names
var resourceGroupName = '${abbrs.resourcesResourceGroups}${environmentName}'
var aksClusterName = !empty(clusterName) ? clusterName : '${abbrs.containerServiceManagedClusters}${resourceToken}'
var logAnalyticsName = '${abbrs.operationalInsightsWorkspaces}${resourceToken}'
var actionGroupName = 'sre-agent-alerts'

// Resource Group
resource rg 'Microsoft.Resources/resourceGroups@2022-09-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

// Log Analytics Workspace
module logAnalytics './modules/log-analytics.bicep' = {
  name: 'log-analytics'
  scope: rg
  params: {
    name: logAnalyticsName
    location: location
    tags: tags
  }
}

// AKS Cluster
module aks './modules/aks.bicep' = {
  name: 'aks-cluster'
  scope: rg
  params: {
    name: aksClusterName
    location: location
    tags: tags
    nodeCount: nodeCount
    nodeVmSize: nodeVmSize
    logAnalyticsWorkspaceId: logAnalytics.outputs.id
  }
}

// Action Group for Alerts
module actionGroup './modules/action-group.bicep' = {
  name: 'action-group'
  scope: rg
  params: {
    name: actionGroupName
    notificationEmail: notificationEmail
    tags: tags
  }
}

// Alert Rules
module alertRules './modules/alert-rules.bicep' = {
  name: 'alert-rules'
  scope: rg
  params: {
    clusterName: aksClusterName
    logAnalyticsWorkspaceId: logAnalytics.outputs.id
    actionGroupId: actionGroup.outputs.id
    tags: tags
  }
  dependsOn: [
    aks
  ]
}

// Outputs for azd and scripts
output AZURE_LOCATION string = location
output AZURE_RESOURCE_GROUP string = rg.name
output AKS_CLUSTER_NAME string = aks.outputs.name
output AKS_CLUSTER_ID string = aks.outputs.id
output LOG_ANALYTICS_WORKSPACE_ID string = logAnalytics.outputs.id
output LOG_ANALYTICS_WORKSPACE_NAME string = logAnalytics.outputs.name
output ACTION_GROUP_ID string = actionGroup.outputs.id
output ACTION_GROUP_NAME string = actionGroupName
