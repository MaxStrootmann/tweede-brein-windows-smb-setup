# Mount the Max Tweede Brein SMB share on Windows.
# Password source: Vaultwarden item "Samba brein-max foxtrot".
# Do not commit or paste the password.

$Drive = "Z:"
$Share = "\\100.99.128.30\brein-max"
$User = "mann"

Write-Host "Mounting $Share to $Drive as $User"
net use $Drive /delete /yes 2>$null | Out-Null
net use $Drive $Share /user:$User /persistent:yes

if ($LASTEXITCODE -ne 0) {
  Write-Error "Mount failed. Check Tailscale connectivity and the Vaultwarden password."
  exit $LASTEXITCODE
}

Write-Host "Mounted. Running smoke test..."
Set-Content "$Drive\.smb-test.md" "windows write"
Get-Content "$Drive\.smb-test.md"
Write-Host "OK"
