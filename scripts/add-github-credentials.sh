#!/bin/bash

# Script to add GitHub repository credentials to Argo CD

echo "Adding GitHub repository credentials to Argo CD..."
echo ""
echo "You will need:"
echo "  1. GitHub PAT (Personal Access Token) from https://github.com/settings/tokens"
echo "  2. A username (can be your GitHub username)"
echo ""
echo "Enter your GitHub username:"
read -p "> " GITHUB_USER

echo ""
echo "Enter your GitHub PAT (will not be echoed):"
read -s GITHUB_TOKEN

if [ -z "$GITHUB_USER" ] || [ -z "$GITHUB_TOKEN" ]; then
    echo "Error: Username and token are required"
    exit 1
fi

# Create the repository credential secret
kubectl create secret generic github-credentials \
  --from-literal=type=git \
  --from-literal=url=https://github.com/VFDE-Common \
  --from-literal=password="$GITHUB_TOKEN" \
  --from-literal=username="$GITHUB_USER" \
  -n argocd \
  --dry-run=client -o yaml | kubectl apply -f -

# Add label for Argo CD to discover it
kubectl label secret github-credentials \
  -n argocd \
  argocd.argoproj.io/secret-type=repo-creds \
  --overwrite

echo ""
echo "✓ GitHub credentials added to Argo CD"
echo ""
echo "Triggering application sync..."
kubectl annotate application guestbook \
  -n argocd \
  argocd.argoproj.io/compare-result=unknown \
  --overwrite

echo "✓ Sync triggered. Checking status in 5 seconds..."
sleep 5
kubectl get application guestbook -n argocd
