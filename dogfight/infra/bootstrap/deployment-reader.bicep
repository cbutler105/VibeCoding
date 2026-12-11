targetScope = 'subscription'

@description('Principal ID of the environment-scoped deployment identity.')
param principalId string

resource deploymentReader 'Microsoft.Authorization/roleDefinitions@2022-04-01' = {
  name: guid(subscription().id, 'dogfight-deployment-reader')
  properties: {
    roleName: 'Dogfight Deployment Reader ${uniqueString(subscription().id)}'
    description: 'Read subscription deployments for azd environment refresh.'
    type: 'CustomRole'
    assignableScopes: [subscription().id]
    permissions: [
      {
        actions: ['Microsoft.Resources/deployments/read']
        notActions: []
        dataActions: []
        notDataActions: []
      }
    ]
  }
}

resource assignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(subscription().id, principalId, deploymentReader.id)
  properties: {
    principalId: principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: deploymentReader.id
  }
}
