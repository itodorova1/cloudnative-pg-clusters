# CloudNativePG Example Configurations

Cloud-specific values files for the **base chart** [cnpg-cluster](../cnpg-cluster/). Layer them on top of a scenario preset from [../cnpg-cluster/presets/](../cnpg-cluster/presets/):

```console
helm upgrade --install my-db ../cnpg-cluster \
  -f ../cnpg-cluster/presets/<scenario>.yaml \
  -f <scenario>/values-<cloud>.yaml \
  -n my-db --create-namespace
```

Standalone has no preset — just pick the cloud example directly:

```console
helm upgrade --install my-db ../cnpg-cluster \
  -f cluster/values-<cloud>.yaml \
  -n my-db --create-namespace
```

## Scenario × cloud matrix

| Scenario   | AWS | Azure | Google |
|-----------|-----|-------|--------|
| Standalone | [cluster/values-aws.yaml](cluster/values-aws.yaml) | [cluster/values-azure.yaml](cluster/values-azure.yaml) | [cluster/values-google.yaml](cluster/values-google.yaml) |
| Backup     | [backup/values-aws.yaml](backup/values-aws.yaml) | [backup/values-azure.yaml](backup/values-azure.yaml) | [backup/values-google.yaml](backup/values-google.yaml) |
| PITR       | [pitr/values-aws.yaml](pitr/values-aws.yaml) | [pitr/values-azure.yaml](pitr/values-azure.yaml) | [pitr/values-google.yaml](pitr/values-google.yaml) |
| Replica    | [replica/values-aws.yaml](replica/values-aws.yaml) | [replica/values-azure.yaml](replica/values-azure.yaml) | [replica/values-google.yaml](replica/values-google.yaml) |

Before installing, set at least:

- **Backup:** `backup.destinationPath`, `backup.barmanObjectStore.serverName`, and ensure the Secret exists (see [Credentials](#credentials)).
- **PITR:** `bootstrap.recovery.source`, `externalClusters` (and optionally `bootstrap.recovery.recoveryTarget.targetTime`).
- **Replica:** `replica.source`, `externalClusters` (connection and optional barman store).

## Credentials

Create Kubernetes Secrets for object storage (Backup and PITR) or ensure the source cluster secrets exist (Replica). Use the same secret name and key as in the example, or override in your values.

| Cloud  | Secret key (typical) | Example secret name in files |
|--------|------------------------|------------------------------|
| Azure  | `AZURE_STORAGE_CONNECTION_STRING` or `AZURE_BLOB_STRING` | `azure-creds` |
| AWS    | `ACCESS_KEY_ID`, `SECRET_ACCESS_KEY`; optional `region` | `aws-creds` |
| Google | `key.json` (GKE) or application credentials | `google-creds` |

**Azure** – store the connection string in a Secret:

```yaml
# Example: create secret from env or file
kubectl create secret generic azure-creds --from-literal=AZURE_STORAGE_CONNECTION_STRING='<connection-string>'
```

**AWS** – access key and secret:

```yaml
kubectl create secret generic aws-creds \
  --from-literal=ACCESS_KEY_ID='<id>' \
  --from-literal=SECRET_ACCESS_KEY='<secret>'
```

**Google** – use GKE workload identity or a key file; see CloudNativePG docs for GCS.

## Prerequisites

- **Storage:** A StorageClass for PVCs if you need a specific one; set `storage.storageClass` (and `walStorage.storageClass`) in values.
- **Certificates (Replica):** TLS certs for replication if you use `sslKey` / `sslCert` / `sslRootCert` in `externalClusters`.
- **Operator:** CloudNativePG operator must be installed (see root [README](../../README.md)).

## What the preset vs. the cloud example each contribute

- **Preset** (`../cnpg-cluster/presets/<scenario>.yaml`) — scenario-wide shape: bootstrap mode, `postgresql.parameters` tuning, resource requests/limits, a `poolers[]` entry, and `monitoring.enabled + podMonitor.enabled`. Cloud-agnostic; leaves endpoints, bucket paths, and credential Secret refs blank.
- **Cloud example** (`<scenario>/values-<cloud>.yaml`) — fills in the blanks: `destinationPath`, `barmanObjectStore.endpointURL`, `serverName`, and the matching credential block (`s3Credentials` / `azureCredentials` / `googleCredentials`).

Because the last `-f` wins, your own overrides file placed after the cloud example can change resources, add databases, set a `nameOverride`, etc.

## Scenario summary

1. **Standalone** – New cluster, backup disabled. No preset; just pick the cloud example.
2. **Backup** – `backup.enabled: true`, scheduled backups, initdb bootstrap.
3. **PITR** – `point_in_time_recovery: true`, `bootstrap.recovery` with optional `recoveryTarget.targetTime`, `externalClusters[]` pointing at the source backup location.
4. **Replica** – `replica.enabled: true`, `bootstrap.recovery`, `externalClusters[]` with `connectionParameters` and `sslKey`/`sslCert`/`sslRootCert`.

## Notes

- These examples are for demonstration and should be customized (resources, storage, secrets) for your environment.
- Validate cluster, StorageClass, and credentials before deploying.
- For full options, see the [CloudNativePG cluster chart](https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/README.md) and [cnpg-cluster README](../cnpg-cluster/README.md).

## Storage provider status

| Provider        | Backup / PITR | Replica |
|-----------------|----------------|--------|
| Azure Blob      | Tested         | Tested |
| AWS S3          | Supported      | Supported |
| Google GCS      | Supported      | Supported |
| MinIO (S3‑compat) | Supported    | Supported |

Adapt the credential and endpoint format from the Azure examples to other S3‑compatible or GCS backends as needed.
