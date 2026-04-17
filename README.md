# CloudNativePG Helm Clusters Charts

CloudNativePG Helm Charts for Standalone, Backup, PITR (Point-in-Time Recovery), and Replica clusters. Use **one chart** (`cnpg-cluster`) and layer a **scenario preset** with a **cloud example** to fill in the details.

## How it works

- **Base chart**: [charts/cnpg-cluster/](charts/cnpg-cluster/) — the only chart; all templates live here.
- **Presets** ([charts/cnpg-cluster/presets/](charts/cnpg-cluster/presets/)) — scenario shape (backup, PITR, replica): pooler, monitoring, tuning, resource defaults. Cloud-agnostic.
- **Examples** ([charts/examples/](charts/examples/)) — cloud-specific values (endpoints, bucket paths, credential Secret refs) for AWS, Azure, Google.

Install = base chart + preset (for non-standalone scenarios) + cloud example.

## Which scenario?

| Scenario | Use case | Preset | Cloud example |
|----------|----------|--------|---------------|
| **Standalone** | New PostgreSQL cluster, no backup | _(none needed)_ | [cluster/values-*.yaml](charts/examples/cluster/) |
| **Backup** | New cluster with scheduled backups to object storage | [backup.yaml](charts/cnpg-cluster/presets/backup.yaml) | [backup/values-*.yaml](charts/examples/backup/) |
| **PITR** | Restore from backup to a point in time | [pitr.yaml](charts/cnpg-cluster/presets/pitr.yaml) | [pitr/values-*.yaml](charts/examples/pitr/) |
| **Replica** | Read replica or DR from another cluster | [replica.yaml](charts/cnpg-cluster/presets/replica.yaml) | [replica/values-*.yaml](charts/examples/replica/) |

Replace `*` with your cloud: `aws`, `azure`, or `google`.

## Prerequisites

### 1. Install the CloudNativePG operator

[![Stack Overflow](https://img.shields.io/badge/stackoverflow-cloudnative--pg-blue?logo=stackoverflow&logoColor=%23F48024)](https://stackoverflow.com/questions/tagged/cloudnative-pg) [![GitHub License](https://img.shields.io/github/license/cloudnative-pg/charts)](https://github.com/cloudnative-pg/charts/blob/main/LICENSE)

The [CloudNativePG operator](https://cloudnative-pg.io) must be installed in your cluster (created and sponsored by [EDB](https://www.enterprisedb.com/)).

```console
helm repo add cnpg https://cloudnative-pg.github.io/charts
helm upgrade --install cnpg \
  --namespace cnpg-system \
  --create-namespace \
  cnpg/cloudnative-pg
```

Refer to the [Operator Chart documentation](https://github.com/cloudnative-pg/cloudnative-pg) for advanced configuration and monitoring.

### 2. Credentials (Backup, PITR, Replica)

For Backup, PITR, or Replica scenarios you need Kubernetes Secrets for your object storage or source cluster. See [charts/examples/README.md](charts/examples/README.md#credentials) for exact secret names and keys per cloud.

## Quick start

**Standalone** (new cluster, no backup):

```console
helm upgrade --install my-db charts/cnpg-cluster \
  -f charts/examples/cluster/values-azure.yaml \
  --namespace my-db --create-namespace
```

**Backup** (scheduled backups to object storage):

```console
helm upgrade --install my-db charts/cnpg-cluster \
  -f charts/cnpg-cluster/presets/backup.yaml \
  -f charts/examples/backup/values-aws.yaml \
  --namespace my-db --create-namespace
```

**PITR** (restore from backup to a point in time):

```console
helm upgrade --install my-db charts/cnpg-cluster \
  -f charts/cnpg-cluster/presets/pitr.yaml \
  -f charts/examples/pitr/values-aws.yaml \
  --namespace my-db --create-namespace
```

Set `bootstrap.recovery.source`, `externalClusters[0].name/barmanObjectStore`, and optionally `bootstrap.recovery.recoveryTarget.targetTime` in your own overrides.

**Replica** (streaming standby from another cluster):

```console
helm upgrade --install my-db charts/cnpg-cluster \
  -f charts/cnpg-cluster/presets/replica.yaml \
  -f charts/examples/replica/values-aws.yaml \
  --namespace my-db --create-namespace
```

Set `replica.source`, `externalClusters[0].connectionParameters`, and the `sslKey` / `sslCert` / `sslRootCert` Secret references to match your source cluster.

The **last `-f` wins**, so your own overrides file can sit after the cloud example to customize release name, namespace, resources, etc. For the full scenario × cloud matrix and credential Secret formats, see [charts/examples/README.md](charts/examples/README.md).

## Documentation

- [Example configurations and scenario × cloud matrix](charts/examples/README.md)
- [Cluster chart details](charts/cnpg-cluster/README.md)
- [CloudNativePG Cluster Chart documentation](https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/README.md) (upstream)
