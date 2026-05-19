#!/bin/bash
# Quick JWT generator for demo
# Uses jwt.io format - copy the token from the website

echo "Go to: https://jwt.io"
echo ""
echo "Algorithm: HS256"
echo ""
echo "Payload (paste in Decoded section):"
echo '{
  "sub": "demo-user",
  "exp": 9999999999
}'
echo ""
echo "Secret (paste in Verify Signature section):"
echo "super-secret-demo-key-please-change-and-keep-64-bytes-long----------"
echo ""
echo "Copy the encoded token from the left side and use it in Postman as {{jwt_token}}"
