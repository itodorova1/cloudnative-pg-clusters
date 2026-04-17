# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This repository contains a single Helm chart, [cnpg-cluster](charts/cnpg-cluster/), that deploys a PostgreSQL cluster on Kubernetes via the [CloudNativePG operator](https://cloudnative-pg.io).

Four scenarios are supported — **standalone**, **backup** (scheduled backups), **PITR** (point-in-time recovery), and **replica** (streaming standby). A scenario is selected by layering a **preset** file with a **cloud example** file via `helm -f`.

This is not an application; there is no code to build or test. The repository ships Kubernetes manifests and Helm templates only.

## Prerequisites

The CloudNativePG operator must be installed in the cluster before any `cnpg-cluster` release:

```bash
helm repo add cnpg https://cloudnative-pg.github.io/charts
helm upgrade --install cnpg \
  --namespace cnpg-system \
  --create-namespace \
  cnpg/cloudnative-pg
```

## Common commands

**Lint:**
```bash
helm lint charts/cnpg-cluster
```

**Render locally (no cluster required):**
```bash
helm template t charts/cnpg-cluster \
  -f charts/cnpg-cluster/presets/backup.yaml \
  -f charts/examples/backup/values-aws.yaml
```

**Install / upgrade (backup scenario, AWS):**
```bash
helm upgrade --install my-db charts/cnpg-cluster \
  -f charts/cnpg-cluster/presets/backup.yaml \
  -f charts/examples/backup/values-aws.yaml \
  --namespace my-db --create-namespace
```

## Chart architecture

### One chart, two layers of values

The four scenarios are **not separate charts**. They are the same chart with two `-f` files layered on top:

1. **Preset** ([charts/cnpg-cluster/presets/](charts/cnpg-cluster/presets/)) — scenario shape, cloud-agnostic. Enables the right conditionals (`backup.enabled`, `point_in_time_recovery`, `replica.enabled`), sets `postgresql.parameters` tuning, `resources`, a `poolers[]` entry, and `monitoring.enabled + podMonitor.enabled`. Leaves endpoints, bucket paths, and credential Secret refs blank.
2. **Cloud example** ([charts/examples/](charts/examples/)) — AWS/Azure/Google-specific values: `barmanObjectStore.endpointURL`, `destinationPath`, `serverName`, and the matching credential block (`s3Credentials` / `azureCredentials` / `googleCredentials`).

Standalone has no preset — the cloud example in [charts/examples/cluster/](charts/examples/cluster/) is enough.

Prior versions shipped three wrapper subcharts (`cnpg-cluster-backup`, `cnpg-cluster-pitr`, `cnpg-cluster-replica`) that only injected values. Those were removed in favor of presets; if you see references to them in issues or history, they map directly to the presets above.

### Templates

[charts/cnpg-cluster/templates/](charts/cnpg-cluster/templates/) has four files:

- `cnpg-cluster.yaml` — the `Cluster` CRD. Bootstrap method, backup, replica mode, and PITR are all conditional branches in this single template.
- `cnpg-pooler.yaml` — iterates `.Values.poolers[]` and emits one `Pooler` CRD per entry. Each pooler name becomes part of the resource name and an `app.kubernetes.io/pooler` label.
- `cnpg-scheduled-backup.yaml` — a `ScheduledBackup` CRD. Rendered only when `backup.enabled` is true; uses `scheduledBackups.schedule` (6-field cron with seconds).
- `serviceaccount.yaml` — a `ServiceAccount` rendered when `serviceAccount.create` is true (default). `Cluster.spec.serviceAccountTemplate` references it.

### Bootstrap logic in `cnpg-cluster.yaml`

The bootstrap block is mutually exclusive, evaluated in this order:

1. `bootstrap.initdb` set → fresh cluster via `initdb`
2. `bootstrap.recovery` set → restore from object store (used for both full recovery and PITR; setting `point_in_time_recovery: true` adds a `recoveryTarget.targetTime` field)
3. `bootstrap.pg_basebackup` set → stream from a live source cluster
4. Otherwise → empty `bootstrap:` key is emitted; the operator accepts this and falls back to its own defaults

### Credentials are never in the chart

Backup / recovery / replication credentials are always references to Kubernetes `Secret` objects by name and key (e.g. `azureCredentials.connectionString.name`). The Secret must exist in the target namespace before `helm install`; the chart does not create it.

All three backends are wired through helpers in [_helpers.tpl](charts/cnpg-cluster/templates/_helpers.tpl) — `cnpg-cluster.s3Credentials`, `cnpg-cluster.azureCredentials`, `cnpg-cluster.googleCredentials` — and called from both the top-level `backup.barmanObjectStore` block and each `externalClusters[].barmanObjectStore` block.

### Image selection

Two modes, chosen via [_helpers.tpl:86](charts/cnpg-cluster/templates/_helpers.tpl#L86):

- Default: `imageName: {repository}:{tag}` — plain image reference.
- `imageCatalog.create: true`: emits an `imageCatalogRef` pointing at an `ImageCatalog` CR named like the cluster, with the major version derived from `image.tag` via the `cnpg-cluster.postgresqlMajor` helper.

### Monitoring

The `Cluster.spec.monitoring.enablePodMonitor` flag renders as `and .Values.monitoring.enabled .Values.monitoring.podMonitor.enabled`. Both must be true to get a PodMonitor.

## Preset vs. cloud example files

Two directories hold YAML you can pass with `-f`:

- [charts/cnpg-cluster/presets/](charts/cnpg-cluster/presets/) — scenario shape, cloud-agnostic. Use with any cloud example.
- [charts/examples/](charts/examples/) — per-cloud values (AWS/Azure/Google) for every scenario. The `cluster/` subdirectory is standalone-only (no preset required).

Keep both layers in sync when the chart's value schema changes. Because the last `-f` wins, users can stack their own override file after the cloud example.

## When editing the chart

- If you rename or restructure a values key, update: the three presets, the twelve cloud examples, and the templates that reference it. `helm template` is the fastest way to catch mismatches.
- Don't reintroduce the `cnpg-cluster-{backup,pitr,replica}` wrapper charts. They were intentionally removed.
- The `config/` directory (if present, untracked) is orthogonal to the chart and should not be referenced from chart docs.
