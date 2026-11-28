param connections_Connection_KnowledgeHub_CS2_name string = 'Connection-KnowledgeHub-CS2'
param virtualNetworkGateways_VPNGW_CS2_externalid string = '/subscriptions/12108e41-92d4-4804-99d2-7870f89a073b/resourceGroups/RG-CS2-Network/providers/Microsoft.Network/virtualNetworkGateways/VPNGW-CS2'
param localNetworkGateways_LNG_KnowledgeHub_CS2_externalid string = '/subscriptions/12108e41-92d4-4804-99d2-7870f89a073b/resourceGroups/RG-CS2-Network/providers/Microsoft.Network/localNetworkGateways/LNG-KnowledgeHub-CS2'

resource connections_Connection_KnowledgeHub_CS2_name_resource 'Microsoft.Network/connections@2025-09-01' = {
  name: connections_Connection_KnowledgeHub_CS2_name
  location: 'germanywestcentral'
  tags: {
    Project: 'CS2'
    Environment: 'Lab'
    Owner: 'IT'
    Service: 'Network'
    CostCenter: 'KnowledgeHub'
  }
  properties: {
    virtualNetworkGateway1: {
      id: virtualNetworkGateways_VPNGW_CS2_externalid
      properties: {}
    }
    localNetworkGateway2: {
      id: localNetworkGateways_LNG_KnowledgeHub_CS2_externalid
      properties: {}
    }
    connectionType: 'IPsec'
    connectionProtocol: 'IKEv2'
    routingWeight: 0
    authenticationType: 'PSK'
    enableBgp: false
    useLocalAzureIpAddress: false
    usePolicyBasedTrafficSelectors: false
    ipsecPolicies: []
    trafficSelectorPolicies: []
    tunnelProperties: []
    expressRouteGatewayBypass: false
    enablePrivateLinkFastPath: false
    dpdTimeoutSeconds: 45
    connectionMode: 'Default'
    gatewayCustomBgpIpAddresses: []
    routingConfiguration: {}
  }
}
