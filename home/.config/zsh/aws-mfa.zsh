# aws-mfa: refresh an AWS MFA session profile and switch the current shell to it.
#
#   aws-mfa 123456
#
# Calls `sts get-session-token` with the long-term credentials in the source
# profile and writes the temporary keys into the session profile (they are never
# printed). Exports AWS_PROFILE so the rest of this shell uses the session.
#
# No account details live in this file. Override per machine in ~/.zshrc.local:
#   AWS_MFA_SOURCE_PROFILE  long-term credentials profile   (default: default)
#   AWS_MFA_PROFILE         profile that receives the session (default: beta-mfa)
#   AWS_MFA_SERIAL          MFA device ARN (default: first device on the IAM user)
#   AWS_MFA_DURATION        session length in seconds (default: 129600 = 36h,
#                           the AWS maximum for IAM users)

aws-mfa() {
  emulate -L zsh

  local code="$1"
  local source_profile="${AWS_MFA_SOURCE_PROFILE:-default}"
  local profile="${AWS_MFA_PROFILE:-beta-mfa}"
  local duration="${AWS_MFA_DURATION:-129600}"

  if [[ "$code" != [0-9][0-9][0-9][0-9][0-9][0-9] ]]; then
    print -u2 "usage: aws-mfa <6-digit-code>"
    return 1
  fi

  local serial="${AWS_MFA_SERIAL:-}"
  if [[ -z "$serial" ]]; then
    serial=$(aws iam list-mfa-devices --profile "$source_profile" \
      --query 'MFADevices[0].SerialNumber' --output text 2>/dev/null)
  fi
  if [[ -z "$serial" || "$serial" == "None" ]]; then
    print -u2 "aws-mfa: no MFA device found for profile '$source_profile'; set AWS_MFA_SERIAL"
    return 1
  fi

  local creds
  creds=$(aws sts get-session-token \
    --profile "$source_profile" \
    --serial-number "$serial" \
    --token-code "$code" \
    --duration-seconds "$duration" \
    --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken,Expiration]' \
    --output text) || return 1

  local access_key secret_key session_token expiration
  read -r access_key secret_key session_token expiration <<< "$creds"
  if [[ -z "$session_token" ]]; then
    print -u2 "aws-mfa: unexpected response from sts get-session-token"
    return 1
  fi

  aws configure set aws_access_key_id "$access_key" --profile "$profile" &&
    aws configure set aws_secret_access_key "$secret_key" --profile "$profile" &&
    aws configure set aws_session_token "$session_token" --profile "$profile" || return 1

  export AWS_PROFILE="$profile"
  print "aws-mfa: '$profile' active until $expiration (AWS_PROFILE=$profile)"
}
