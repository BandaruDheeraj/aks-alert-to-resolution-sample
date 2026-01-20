@description('Name of the action group')
param name string

@description('Email address for notifications')
param notificationEmail string = ''

@description('Tags for the resource')
param tags object = {}

resource actionGroup 'Microsoft.Insights/actionGroups@2023-01-01' = {
  name: name
  location: 'global'
  tags: tags
  properties: {
    groupShortName: 'SREAgent'
    enabled: true
    emailReceivers: !empty(notificationEmail) ? [
      {
        name: 'Admin'
        emailAddress: notificationEmail
        useCommonAlertSchema: true
      }
    ] : []
    // Note: Add SRE Agent webhook here after deployment
    // webhookReceivers: [
    //   {
    //     name: 'SREAgentWebhook'
    //     serviceUri: '<SRE_AGENT_WEBHOOK_URL>'
    //     useCommonAlertSchema: true
    //   }
    // ]
  }
}

output id string = actionGroup.id
output name string = actionGroup.name
