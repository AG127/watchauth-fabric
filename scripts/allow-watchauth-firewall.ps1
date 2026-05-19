# Run in PowerShell *as Administrator* so phones on hotspot can reach the backend on port 8080.
# Windows often classifies iPhone hotspot Wi-Fi as "Public"; the default Private-only rule blocks inbound traffic.

$ruleName = 'WatchAuth Backend 8080'
$existing = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
if ($existing) {
    Set-NetFirewallRule -DisplayName $ruleName -Profile Any -Enabled True
    Write-Host "Updated rule '$ruleName' for all network profiles."
} else {
    New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Action Allow -Protocol TCP -LocalPort 8080 -Profile Any
    Write-Host "Created rule '$ruleName' for all network profiles."
}
Write-Host "Phones can now reach http://<laptop-ip>:8080 when the Spring backend is running."
