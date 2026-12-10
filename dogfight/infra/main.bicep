targetScope = 'subscription'

@minLength(3)
@maxLength(16)
param environmentName string
param location string
param staticWebAppLocation string
param communicationDataLocation string
param sqlAdminGroupId string
param sqlAdminGroupName string
@description('Explicit IPv4 addresses for approved API egress and SQL administration. Never use 0.0.0.0.')
param sqlAllowedIps array = []
param apiImage string = 'mcr.microsoft.com/dotnet/samples:aspnetapp'

resource resourceGroup 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: 'rg-${environmentName}'
  location: location
  tags: {
    'azd-env-name': environmentName
    application: 'dogfight'
  }
}

module resources './resources.bicep' = {
  name: 'dogfight-${environmentName}'
  scope: resourceGroup
  params: {
    environmentName: environmentName
    location: location
    staticWebAppLocation: staticWebAppLocation
    communicationDataLocation: communicationDataLocation
    sqlAdminGroupId: sqlAdminGroupId
    sqlAdminGroupName: sqlAdminGroupName
    sqlAllowedIps: sqlAllowedIps
    apiImage: apiImage
  }
}

output AZURE_LOCATION string = location
output AZURE_RESOURCE_GROUP string = resourceGroup.name
output AZURE_CONTAINER_REGISTRY_ENDPOINT string = resources.outputs.registryEndpoint
output AZURE_CONTAINER_REGISTRY_NAME string = resources.outputs.registryName
output AZURE_CONTAINER_APPS_ENVIRONMENT_ID string = resources.outputs.containerEnvironmentId
output SERVICE_API_NAME string = resources.outputs.apiName
output SERVICE_API_ENDPOINT_URL string = resources.outputs.apiUrl
output SERVICE_WEB_NAME string = resources.outputs.webName
output SERVICE_WEB_ENDPOINT_URL string = resources.outputs.webUrl
output SQL_SERVER_NAME string = resources.outputs.sqlServerName
output SQL_SERVER_FQDN string = resources.outputs.sqlServerFqdn
output SQL_DATABASE_NAME string = resources.outputs.databaseName
output API_IDENTITY_NAME string = resources.outputs.identityName
output API_IDENTITY_PRINCIPAL_ID string = resources.outputs.identityPrincipalId
output API_IDENTITY_CLIENT_ID string = resources.outputs.identityClientId
