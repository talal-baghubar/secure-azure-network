# Secure Azure Network

A home lab that builds a segmented Azure network with PowerShell, then tests that the security rules really work. Personal account, free-tier VM sizes, dummy data only.

## Architecture

```mermaid
flowchart LR
  net([Internet])
  subgraph vnet["vnet-lab 10.20.0.0/16 (West Central US)"]
    subgraph pub["snet-public 10.20.1.0/24, nsg-public"]
      web["vm-web<br/>public IP"]
    end
    subgraph priv["snet-private 10.20.2.0/24, nsg-private"]
      app["vm-app<br/>no public IP"]
    end
  end
  net -->|TCP 80 allowed| web
  web -->|TCP 8080 allowed| app
  net -.->|SSH denied| web
  web -.->|SSH denied| app
```

## Security rules

| NSG | Priority | Direction | Rule |
|---|---|---|---|
| nsg-public | 100 | In | Allow TCP 80 from Internet |
| nsg-public | 110 | In | Allow TCP 22 from 168.63.129.16 (Bastion Developer) |
| nsg-public | 4000 | In | Deny all |
| nsg-private | 100 | In | Allow TCP 8080 from the public subnet |
| nsg-private | 110 | In | Allow TCP 22 from 168.63.129.16 (Bastion Developer) |
| nsg-private | 4000 | In | Deny all |
| nsg-private | 4000 | Out | Deny Internet |

Azure's built-in `AllowVnetInBound` rule (65000) lets all VNet traffic through. The explicit deny at 4000 is what actually isolates the private subnet.

## Test results

| Test | Result |
|---|---|
| Internet to web, port 80 | Allowed |
| Internet to web, port 22 | Denied |
| Web to app, port 8080 | Allowed |
| Web to app, port 22 | Denied |
| Internet to app | No route (no public IP) |

VNet flow logs confirmed which rule allowed or denied each connection.

![Traffic tests](screenshots/07-traffic-tests.png)
![Flow logs](screenshots/08-flow-logs.png)

## Scripts

| Script | What it does |
|---|---|
| `01-network.ps1` | VNet and subnets |
| `02-nsg.ps1` | NSGs and subnet association |
| `03-vms.ps1` | Two Ubuntu VMs, SSH key authentication only |
| `04-bastion-nsg.ps1` | SSH allow rule for Bastion Developer |
| `05-flowlogs.ps1` | Storage account and VNet flow log |
| `06-read-flowlogs.ps1` | Downloads and summarises the flow logs |

## Problems and what I learned

- **VM sizes restricted:** every B-series size was unavailable in North Europe on a new subscription. I scanned all regions with `Get-AzComputeResourceSku` and moved to West Central US.
- **Bastion Developer did not connect:** sessions dropped on both VMs. SSH debug logs showed Bastion closing the connection before the SSH handshake, so no key was ever offered. The cause is not confirmed. I ran the tests with Azure Run Command instead of opening SSH to the internet.
- **Refused vs timed out:** "refused" meant the packet arrived but nothing was listening. A timeout meant it was dropped.

## Cleanup

The lab resources were deleted after testing to stop charges.
