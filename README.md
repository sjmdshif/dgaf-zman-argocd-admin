# KubeVerse-argocd-admin

Argo CD administration repository using a Comsafe-style GitOps hierarchy.

## Structure

- `argocd/root/`: Root app-of-apps Applications for `dev`, `stage`, and `prod`
- `argocd-apps/base/platform/`: Base Argo Applications (service definitions)
- `argocd-apps/overlays/<env>/platform/`: Environment overlays and value patches
- `argocd-projects/nonprod/` and `argocd-projects/prod/`: AppProjects per environment
- `argocd-apps/base/guestbook-app.yaml`: Legacy single-app file kept for backwards compatibility

## Strategy

This repo follows a promotion strategy:

1. `dev` tracks fast-moving revisions (`main`)
2. `stage` tracks tested release tags
3. `prod` tracks approved immutable release tags

Each environment overlay patches:

- Argo project name
- Helm chart target revision
- Environment-specific value file
- Sync behavior (prod is manual by default)

## Multi-source pattern

Base applications use two sources:

1. Helm chart source: `https://github.com/KubeVerse-playground/kubeverse-helm-charts.git`
2. Application values source: this repo via `ref: applications_repo`

This mirrors Comsafe's source separation between chart content and environment values.

## Important setup

Before applying the new hierarchy, set the correct repo URL for this repo in the following files:

- `argocd/root/*.yaml`
- `argocd-apps/base/platform/guestbook.yaml`
- `argocd-projects/nonprod/*.yaml`
- `argocd-projects/prod/*.yaml`

Current placeholders use `https://github.com/KubeVerse-playground/kubeverse-argocd-admin.git`.

## Apply order

```bash
kubectl apply -k argocd-projects/nonprod
kubectl apply -k argocd-projects/prod
kubectl apply -k argocd/root
```

## Verify

```bash
kubectl get appprojects -n argocd
kubectl get applications -n argocd
kubectl get applications -n argocd | grep platform
```

## Promotion

Promote by Git change only:

1. Update `targetRevision` in stage/prod overlay patches
2. Commit and merge
3. Argo CD reconciles to the promoted immutable version
