# Lab notes: Secure Azure Network

## Day 1-2 (2026-12-20/21)
- Region: West Central US. North Europe had every B-series size restricted for the free subscription; scanned regions with Get-AzComputeResourceSku.
- PowerShell: plain Connect-AzAccount works; device-code login failed (error 530035). Always check Get-AzContext before creating anything.
- VNet 10.20.0.0/16: snet-public 10.20.1.0/24, snet-private 10.20.2.0/24. New subnets are private by default (DefaultOutboundAccess False).
- NSGs: nsg-public (allow 80 from Internet, deny rest), nsg-private (allow 8080 from public subnet only, explicit deny in, deny Internet out).
- Lesson: built-in AllowVnetInBound (65000) allows all VNet traffic, so an explicit deny at a lower number (4000) is needed to isolate the private subnet.
- Git: run `git rev-parse --show-toplevel` before the first commit; clone instead of `git init` when the remote exists.
- Execution policy: `Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned` per window.


## Day 2 (2026-12-21): Phase 3
- Free account: 750 hours each of B2pts v2 and B2ats v2; credit window is ~30 days, then must upgrade to keep free services. Finish and delete the RG before then.
- Created vm-web (snet-public, public IP) and vm-app (snet-private, no public IP) with scripts/03-vms.ps1; SSH key auth only, no passwords.
- Test from the internet: port 80 = connection refused (allowed by NSG, no listener); port 22 = timed out (dropped by NSG deny at 4000).
- Refused vs timed out: refused means the packet arrived; timeout means something dropped it.
- Both VMs deallocated at end of session.
- Get-AzConsumptionBudget returned 422; verified the budget in the portal instead.

## Day 3 (2026-12-22): Bastion and traffic tests
- Added Allow-Bastion-SSH (110, TCP 22 from 168.63.129.16) to both NSGs.
- Bastion Developer disconnected on both VMs. sshd debug log: Bastion closed the connection before sending its SSH greeting, so the fault was not the key or the VM. Cause not confirmed.
- Workaround: Azure Run Command, so no extra inbound rules.
- Tests: internet to web:80 OK; web to app:8080 OK; web to app:22 blocked; app has no public IP.

## Day 3: Phase 6, flow logs
- VNet flow log fl-vnet-lab to a storage account, 7-day retention (NSG flow logs can no longer be created).
- Logs showed allowed web traffic, denied SSH from the internet, and web to app:22 leaving one subnet but denied entering the other.
- Internet scanners reached the public IP within minutes.
