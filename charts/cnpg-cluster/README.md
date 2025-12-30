# CloudNativePG Cluster Helm Chart

A robust, standard-compliant Helm chart for deploying PostgreSQL clusters using [CloudNativePG](https://cloudnative-pg.io/).

## Features

- **Standard Kubernetes Labels**: Fully complies with `app.kubernetes.io` recommended labels.
- **Multiple Poolers**: Support for deploying multiple PgBouncer pooler configurations.
- **Image Catalog**: Integrated support for CloudNativePG Image Catalogs.
- **Flexible Storage**: Separate configuration for data and WAL storage.
- **Backup & Recovery**: Built-in support for S3, Azure, and GCS backends with secure credential handling.
- **Monitoring**: Configurable `PodMonitor` support for Prometheus integration.
- **Scheduling**: Full support for `nodeSelector`, `affinity`, `tolerations`, and `topologySpreadConstraints`.
- **GitOps Ready**: Designed for declarative properties and flexibility.

## Usage

### Install

```bash
helm install my-cluster charts/cnpg-cluster
```

### Configuration

The `values.yaml` file is structured to be intuitive. Here are some key configurations:

#### Deployment
```yaml
instances: 3
image:
  tag: "16.1"
```

#### Poolers
You can define multiple poolers:
```yaml
poolers:
  - name: rw
    type: rw
    instances: 2
    pgbouncer:
      poolMode: session
  - name: ro
    type: ro
    instances: 2
```

#### Backups
Enable backups to S3:
```yaml
backup:
  enabled: true
  destinationPath: s3://my-bucket/backups
  s3Credentials:
    accessKeyId:
      name: my-secret
      key: access-key
    secretAccessKey:
      name: my-secret
      key: secret-key
```

#### Monitoring
Enable Prometheus monitoring:
```yaml
monitoring:
  enabled: true
  podMonitor:
    enabled: true
```

## Requirements

- Kubernetes 1.25+
- Helm 3+
- CloudNativePG Operator installed in the cluster
