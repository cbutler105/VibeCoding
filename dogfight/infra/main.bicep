targetScope = 'resourceGroup'

@minLength(2)
@maxLength(10)
@allowed([
  'test'
  'production'
])
@description('Short environment name, for example test or production.')
param environmentName string

param location string = resourceGroup().location

@description('GitHub repository in owner/name form.')
param githubRepository string

@description('Object ID of the human Entra administrator for Azure SQL.')
param sqlAdminObjectId string

@description('Display name of the human Entra administrator for Azure SQL.')
param sqlAdminDisplayName string

@description('Enable the broad Azure-services SQL firewall exception only after security review.')
param allowAzureServicesFirewall bool = false

@description('Enable the public Key Vault endpoint only after network security review.')
param allowPublicKeyVaultNetworkAccess bool = false

@description('Initial container image; azd replaces this during deployment.')
param apiImage string = 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest'

var suffix = uniqueString(resourceGroup().id)
var baseName = 'dogfight-${environmentName}-${suffix}'
var shortName = 'df${environmentName}${suffix}'
var appIdentityName = take('${shortName}-app', 24)
var deployIdentityName = take('${shortName}-deploy', 24)
var keyVaultName = take(replace('df-${environmentName}-${suffix}', '-', ''), 24)
var sqlServerName = take(replace('${baseName}-sql', '-', ''), 63)
var acrName = shortName
var contributorRoleId = 'b24988ac-6180-42a0-ab88-20f7382dd24c'
var readerRoleId = 'acdd72a7-3385-48ef-bd42-f606fba81ae7'
var acrPullRoleId = '7f951dda-4ed3-4680-a7ca-43fe172d538d'
var acrPushRoleId = '8311e382-0749-4cb8-b61a-304f252e45ec'
var keyVaultSecretsUserRoleId = '4633458b-17de-408a-b874-0445c86b69e6'
var federatedSubject = 'repo:${githubRepository}:environment:${environmentName}'

resource appIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: appIdentityName
  location: location
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
}

resource deployIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: deployIdentityName
  location: location
  tags: {
    application: 'dogfight'
    environment: environmentName
    purpose: 'github-deployment'
  }
}

resource githubFederatedCredential 'Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials@2023-01-31' = {
  parent: deployIdentity
  name: 'github-${environmentName}'
  properties: {
    issuer: 'https://token.actions.githubusercontent.com'
    subject: federatedSubject
    audiences: [
      'api://AzureADTokenExchange'
    ]
  }
}

resource logWorkspace 'Microsoft.OperationalInsights/workspaces@2022-10-01' = {
  name: '${baseName}-logs'
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
  }
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
}

resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: '${baseName}-insights'
  location: location
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: logWorkspace.id
  }
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
}

resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: keyVaultName
  location: location
  properties: {
    tenantId: subscription().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    enableRbacAuthorization: true
    enablePurgeProtection: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 7
    publicNetworkAccess: allowPublicKeyVaultNetworkAccess ? 'Enabled' : 'Disabled'
  }
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
}

resource keyVaultSecretsAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(keyVault.id, appIdentity.name, keyVaultSecretsUserRoleId)
  scope: keyVault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', keyVaultSecretsUserRoleId)
    principalId: appIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

resource sqlServer 'Microsoft.Sql/servers@2023-08-01' = {
  name: sqlServerName
  location: location
  properties: {
    administrators: {
      administratorType: 'ActiveDirectory'
      principalType: 'User'
      login: sqlAdminDisplayName
      sid: sqlAdminObjectId
      tenantId: subscription().tenantId
      azureADOnlyAuthentication: true
    }
    publicNetworkAccess: allowAzureServicesFirewall ? 'Enabled' : 'Disabled'
    minimalTlsVersion: '1.2'
  }
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
}

resource sqlDatabase 'Microsoft.Sql/servers/databases@2023-08-01' = {
  parent: sqlServer
  name: '${baseName}-db'
  location: location
  sku: {
    name: 'GP_S_Gen5_1'
    tier: 'GeneralPurpose'
    family: 'Gen5'
    capacity: 1
  }
  properties: {
    autoPauseDelay: 60
    minCapacity: json('0.5')
    maxSizeBytes: 2147483648
    zoneRedundant: false
    requestedBackupStorageRedundancy: 'Local'
  }
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
}

resource sqlAzureServicesFirewall 'Microsoft.Sql/servers/firewallRules@2023-08-01' = if (allowAzureServicesFirewall) {
  parent: sqlServer
  name: 'AllowAzureServices'
  properties: {
    startIpAddress: '0.0.0.0'
    endIpAddress: '0.0.0.0'
  }
}

resource registry 'Microsoft.ContainerRegistry/registries@2023-07-01' = {
  name: acrName
  location: location
  sku: {
    name: 'Basic'
  }
  properties: {
    adminUserEnabled: false
    publicNetworkAccess: 'Enabled'
  }
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
}

resource appRegistryPullAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(registry.id, appIdentity.name, acrPullRoleId)
  scope: registry
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', acrPullRoleId)
    principalId: appIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

resource deployRegistryPushAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(registry.id, deployIdentity.name, acrPushRoleId)
  scope: registry
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', acrPushRoleId)
    principalId: deployIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

resource communicationService 'Microsoft.Communication/communicationServices@2023-03-31' = {
  name: '${baseName}-communication'
  location: 'global'
  properties: {
    dataLocation: 'United States'
  }
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
}

resource emailService 'Microsoft.Communication/emailServices@2023-03-31' = {
  name: '${baseName}-email'
  location: 'global'
  properties: {
    dataLocation: 'United States'
  }
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
}

resource containerEnvironment 'Microsoft.App/managedEnvironments@2024-03-01' = {
  name: '${shortName}-env'
  location: location
  properties: {
    appLogsConfiguration: {
      destination: 'log-analytics'
      logAnalyticsConfiguration: {
        customerId: logWorkspace.properties.customerId
        sharedKey: logWorkspace.listKeys().primarySharedKey
      }
    }
  }
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
}

resource apiApp 'Microsoft.App/containerApps@2024-03-01' = {
  name: '${shortName}-api'
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${appIdentity.id}': {}
    }
  }
  properties: {
    managedEnvironmentId: containerEnvironment.id
    configuration: {
      activeRevisionsMode: 'Single'
      registries: [
        {
          server: registry.properties.loginServer
          identity: appIdentity.id
        }
      ]
      ingress: {
        external: true
        targetPort: 8080
        transport: 'auto'
        allowInsecure: false
      }
    }
    template: {
      containers: [
        {
          name: 'api'
          image: apiImage
          env: [
            {
              name: 'ASPNETCORE_HTTP_PORTS'
              value: '8080'
            }
            {
              name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
              value: appInsights.properties.ConnectionString
            }
            {
              name: 'ConnectionStrings__DefaultConnection'
              value: 'Server=tcp:${sqlServer.properties.fullyQualifiedDomainName},1433;Database=${sqlDatabase.name};Encrypt=True;TrustServerCertificate=False;Authentication=Active Directory Managed Identity;User Id=${appIdentity.properties.clientId};'
            }
            {
              name: 'KeyVault__Uri'
              value: keyVault.properties.vaultUri
            }
            {
              name: 'AzureCommunicationServices__Endpoint'
              value: communicationService.properties.hostName
            }
          ]
          resources: {
            cpu: json('0.25')
            memory: '0.5Gi'
          }
          probes: [
            {
              type: 'Readiness'
              httpGet: {
                path: '/healthz'
                port: 8080
                scheme: 'HTTP'
              }
              periodSeconds: 10
              initialDelaySeconds: 5
            }
            {
              type: 'Liveness'
              httpGet: {
                path: '/healthz'
                port: 8080
                scheme: 'HTTP'
              }
              periodSeconds: 30
              initialDelaySeconds: 10
            }
          ]
        }
      ]
      scale: {
        minReplicas: 0
        maxReplicas: 2
        rules: [
          {
            name: 'http-scale'
            http: {
              metadata: {
                concurrentRequests: '100'
              }
            }
          }
        ]
      }
    }
  }
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
  dependsOn: [
    appRegistryPullAssignment
  ]
}

resource deployApiAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(apiApp.id, deployIdentity.name, contributorRoleId)
  scope: apiApp
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', contributorRoleId)
    principalId: deployIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

resource staticWebApp 'Microsoft.Web/staticSites@2022-09-01' = {
  name: '${baseName}-web'
  location: location
  sku: {
    name: 'Free'
    tier: 'Free'
  }
  properties: {
    stagingEnvironmentPolicy: 'Enabled'
    allowConfigFileUpdates: true
  }
  tags: {
    application: 'dogfight'
    environment: environmentName
  }
}

resource deployStaticWebAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(staticWebApp.id, deployIdentity.name, contributorRoleId)
  scope: staticWebApp
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', contributorRoleId)
    principalId: deployIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

resource deployReaderAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, deployIdentity.name, readerRoleId)
  scope: resourceGroup()
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', readerRoleId)
    principalId: deployIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

output AZURE_CONTAINER_REGISTRY_ENDPOINT string = registry.properties.loginServer
output AZURE_CONTAINER_REGISTRY_NAME string = registry.name
output AZURE_CONTAINER_APP_NAME string = apiApp.name
output AZURE_CONTAINER_APPS_ENVIRONMENT_NAME string = containerEnvironment.name
output AZURE_CONTAINER_APPS_ENVIRONMENT_ID string = containerEnvironment.id
output AZURE_CONTAINER_APPS_ENVIRONMENT_DEFAULT_DOMAIN string = containerEnvironment.properties.defaultDomain
output AZURE_CONTAINER_APP_FQDN string = apiApp.properties.configuration.ingress.fqdn
output AZURE_STATIC_WEB_APP_NAME string = staticWebApp.name
output AZURE_STATIC_WEB_APP_URL string = 'https://${staticWebApp.properties.defaultHostname}'
output AZURE_SQL_SERVER_NAME string = sqlServer.name
output AZURE_SQL_DATABASE_NAME string = sqlDatabase.name
output API_URL string = 'https://${apiApp.properties.configuration.ingress.fqdn}'
output AZURE_KEY_VAULT_URI string = keyVault.properties.vaultUri
output AZURE_APPLICATION_INSIGHTS_CONNECTION_STRING string = appInsights.properties.ConnectionString
output AZURE_DEPLOYMENT_CLIENT_ID string = deployIdentity.properties.clientId
output AZURE_DEPLOYMENT_PRINCIPAL_ID string = deployIdentity.properties.principalId
output AZURE_APP_MANAGED_IDENTITY_CLIENT_ID string = appIdentity.properties.clientId
