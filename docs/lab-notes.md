\# Lab notes: Secure Azure Network



\## Day 1-2 (2026-12-20/21)

\- Region: West Central US. North Europe had every B-series size restricted for the free subscription; scanned regions with Get-AzComputeResourceSku.

\- PowerShell: plain Connect-AzAccount works; device-code login failed (error 530035). Always check Get-AzContext before creating anything.

\- VNet 10.20.0.0/16: snet-public 10.20.1.0/24, snet-private 10.20.2.0/24. New subnets are private by default (DefaultOutboundAccess False).

\- NSGs: nsg-public (allow 80 from Internet, deny rest), nsg-private (allow 8080 from public subnet only, explicit deny in, deny Internet out).

\- Lesson: built-in AllowVnetInBound (65000) allows all VNet traffic, so an explicit deny at a lower number (4000) is needed to isolate the private subnet.

\- Git: run `git rev-parse --show-toplevel` before the first commit; clone instead of `git init` when the remote exists.

\- Execution policy: `Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned` per window.

