# Quick JWT generator hints for demo (same content as generate-jwt.sh).
Write-Host "Go to: https://jwt.io"
Write-Host ""
Write-Host "Algorithm: HS256"
Write-Host ""
Write-Host "Payload (paste in Decoded section):"
Write-Host @'
{
  "sub": "demo-user",
  "exp": 9999999999
}
'@
Write-Host ""
Write-Host "Secret (paste in Verify Signature section):"
Write-Host "super-secret-demo-key-please-change-and-keep-64-bytes-long----------"
Write-Host ""
Write-Host "Copy the encoded token from the left side and use it in Postman as {{jwt_token}}"
