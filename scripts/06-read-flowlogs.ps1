$sa = Get-AzStorageAccount -ResourceGroupName rg-lab-network | Where-Object StorageAccountName -like "stflowlab*" | Select-Object -First 1
$c = "insights-logs-flowlogflowevent"
$i = 0
$rows = foreach ($b in Get-AzStorageBlob -Container $c -Context $sa.Context | Where-Object { $_.LastModified -gt (Get-Date).AddHours(-1) }) {
  $file = "$env:TEMP\flow$((++$i)).json"   # outside the repo on purpose
  Get-AzStorageBlobContent -Container $c -Blob $b.Name -Destination $file -Context $sa.Context -Force | Out-Null
  foreach ($r in (Get-Content $file -Raw | ConvertFrom-Json).records) {
    foreach ($f in $r.flowRecords.flows) { foreach ($g in $f.flowGroups) { foreach ($t in $g.flowTuples) {
      $x = $t.Split(",")
      [pscustomobject]@{ Rule=$g.rule; Source=$x[1]; Dest=$x[2]; Port=$x[4]; Dir=$x[6]; State=$x[7] }
    } } }
  }
}
$rows | Where-Object { $_.Port -in "22","80","8080" } | Sort-Object Rule,Source,Dest,Port -Unique | Format-Table -AutoSize