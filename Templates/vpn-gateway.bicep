param virtualNetworkGateways_VPNGW_CS2_name string = 'VPNGW-CS2'
param publicIPAddresses_PIP_VPN_CS2_externalid string = '/subscriptions/12108e41-92d4-4804-99d2-7870f89a073b/resourceGroups/RG-CS2-Network/providers/Microsoft.Network/publicIPAddresses/PIP-VPN-CS2'
param virtualNetworks_VNET_Hub_CS2_externalid string = '/subscriptions/12108e41-92d4-4804-99d2-7870f89a073b/resourceGroups/RG-CS2-Network/providers/Microsoft.Network/virtualNetworks/VNET-Hub-CS2'

resource virtualNetworkGateways_VPNGW_CS2_name_resource 'Microsoft.Network/virtualNetworkGateways@2025-09-01' = {
  name: virtualNetworkGateways_VPNGW_CS2_name
  location: 'germanywestcentral'
  tags: {
    Project: 'CS2'
    Environment: 'Lab'
    Owner: 'IT'
    CostCenter: 'KnowledgeHub'
    Service: 'Network'
  }
  properties: {
    enablePrivateIpAddress: false
    virtualNetworkGatewayMigrationStatus: {
      state: 'None'
      phase: 'None'
    }
    ipConfigurations: [
      {
        name: 'VPNGW-IPConfig'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: publicIPAddresses_PIP_VPN_CS2_externalid
          }
          subnet: {
            id: '${virtualNetworks_VNET_Hub_CS2_externalid}/subnets/GatewaySubnet'
          }
        }
      }
    ]
    natRules: []
    virtualNetworkGatewayPolicyGroups: []
    enableBgpRouteTranslationForNat: false
    disableIPSecReplayProtection: false
    sku: {
      name: 'Basic'
      tier: 'Basic'
    }
    gatewayType: 'Vpn'
    vpnType: 'RouteBased'
    enableBgp: false
    enableHighBandwidthVpnGateway: false
    activeActive: false
    vpnGatewayGeneration: 'Generation1'
    allowRemoteVnetTraffic: false
    allowVirtualWanTraffic: false
  }
}
