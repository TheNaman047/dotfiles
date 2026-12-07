#!/usr/bin/env bash
# Refuse any tool call that touches a secret store.
s=$(jq -c '.tool_input // {}')
re='\.tfvars|tfstate|(^|[/ "])\.env([" .]|$)|gopass +(show|cat|otp|clip|-c)|(^|[ ;|&"])pass +show|--with-decryption|WithDecryption|get-secret-value|find-(generic|internet)-password|\.password-store|\.gnupg|\.aws/credentials|terraform +(output|show|state +pull)|kms +decrypt'
if grep -qE "$re" <<<"$s"; then
  echo "Blocked by block-secrets hook: this touches secrets. Give the user the command to run instead." >&2
  exit 2
fi
