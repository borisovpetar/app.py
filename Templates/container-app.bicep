@secure()
param dbPassword string

param containerapps_api_cs2_knowledgehub_name string = 'api-cs2-knowledgehub'
param managedEnvironments_CAE_CS2_externalid string = '/subscriptions/12108e41-92d4-4804-99d2-7870f89a073b/resourceGroups/RG-CS2-Network/providers/Microsoft.App/managedEnvironments/CAE-CS2'

resource containerapps_api_cs2_knowledgehub_name_resource 'Microsoft.App/containerapps@2026-01-01' = {
  name: containerapps_api_cs2_knowledgehub_name
  location: 'Germany West Central'
  tags: {
    Project: 'CS2'
    Owner: 'IT'
    Environment: 'Lab'
    Service: 'API'
    CostCenter: 'KnowledgeHub'
  }
  kind: 'containerapps'
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    managedEnvironmentId: managedEnvironments_CAE_CS2_externalid
    environmentId: managedEnvironments_CAE_CS2_externalid
    workloadProfileName: 'Consumption'
    configuration: {
      secrets: [
        {
          name: 'db-password'
          value: dbPassword
        }
      ]
      activeRevisionsMode: 'Single'
      ingress: {
        external: true
        targetPort: 5000
        exposedPort: 0
        transport: 'Auto'
        traffic: [
          {
            weight: 100
            latestRevision: true
          }
        ]
        allowInsecure: false
        stickySessions: {
          affinity: 'none'
        }
        additionalPortMappings: []
      }
      registries: [
        {
          server: 'acrcs2kh4437.azurecr.io'
          identity: 'system'
        }
      ]
      maxInactiveRevisions: 100
      identitySettings: []
    }
    template: {
      containers: [
        {
          image: 'acrcs2kh4437.azurecr.io/flask-api:v1'
          name: 'bootstrap-container-pre-artifact-upload'
          command: []
          args: []
          env: [
            {
              name: 'DBHOST'
              value: 'psql-cs2-knowledgehub.postgres.database.azure.com'
            }
            {
              name: 'DBNAME'
              value: 'monitoring'
            }
            {
              name: 'DBUSER'
              value: 'cs2user'
            }
            {
              name: 'SSLMODE'
              value: 'require'
            }
            {
              name: 'DBPASSWORD'
              secretRef: 'db-password'
            }
          ]
          resources: {
            cpu: json('0.5')
            memory: '1Gi'
          }
          probes: [
            {
              type: 'Liveness'
              failureThreshold: 3
              periodSeconds: 10
              successThreshold: 1
              tcpSocket: {
                port: 5000
              }
              timeoutSeconds: 5
            }
            {
              type: 'Readiness'
              failureThreshold: 48
              periodSeconds: 5
              successThreshold: 1
              tcpSocket: {
                port: 5000
              }
              timeoutSeconds: 5
            }
            {
              type: 'Startup'
              failureThreshold: 240
              initialDelaySeconds: 1
              periodSeconds: 1
              successThreshold: 1
              tcpSocket: {
                port: 5000
              }
              timeoutSeconds: 3
            }
          ]
        }
      ]
      scale: {
        minReplicas: 1
        maxReplicas: 10
        cooldownPeriod: 300
        pollingInterval: 30
        rules: [
          {
            name: 'http-scaler'
            http: {
              metadata: {
                concurrentRequests: '10'
              }
            }
          }
        ]
      }
      volumes: []
    }
  }
}
