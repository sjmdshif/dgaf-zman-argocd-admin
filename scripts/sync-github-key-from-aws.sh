#!/bin/bash

# Script to sync AWS Secrets Manager SSH key to Kubernetes secret for Argo CD
# Run this as a CronJob or manually to keep credentials in sync

set -e

NAMESPACE="argocd"
SECRET_NAME="github-ssh-key-aws"
AWS_SECRET_NAME="argocd/github-ssh-key"
AWS_REGION="${AWS_REGION:-us-east-1}"  # Set via environment or default
AWS_PROFILE="sandbox-fulladmin"

echo "Fetching SSH key from AWS Secrets Manager..."

# Fetch from Secrets Manager
SSH_KEY=$(aws secretsmanager get-secret-value \
  --secret-id "$AWS_SECRET_NAME" \
  --region "$AWS_REGION" \
  --profile "$AWS_PROFILE" \
  --query 'SecretString' \
  --output text)

if [ -z "$SSH_KEY" ]; then
    echo "Error: Failed to fetch SSH key from Secrets Manager"
    exit 1
fi

echo "Creating Kubernetes secret..."

# Delete existing secret if it exists
kubectl delete secret "$SECRET_NAME" -n "$NAMESPACE" 2>/dev/null || true
sleep 1

# Create new secret with SSH key
kubectl create secret generic "$SECRET_NAME" \
  --from-file=ssh-privatekey=/dev/stdin \
  --from-file=known_hosts=<(ssh-keyscan github.com 2>/dev/null) \
  -n "$NAMESPACE" \
  <<< "$SSH_KEY"

# Label for Argo CD
kubectl label secret "$SECRET_NAME" \
  -n "$NAMESPACE" \
  argocd.argoproj.io/secret-type=repository \
  --overwrite

echo "✓ SSH key synced from AWS Secrets Manager to Kubernetes"
echo "Secret: $SECRET_NAME in namespace: $NAMESPACE"

# Restart repo-server to pick up new secret
echo "Restarting Argo CD repo-server..."
kubectl rollout restart deployment/argocd-repo-server -n "$NAMESPACE"
