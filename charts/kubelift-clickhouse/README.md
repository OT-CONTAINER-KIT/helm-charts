# kubelift-clickhouse

Single-instance ClickHouse for KubeLift. Installs into the release namespace.

| Value | Default | Notes |
| --- | --- | --- |
| `image.registry` / `repository` / `tag` | `docker.io` / `clickhouse/clickhouse-server` / `25.8` | |
| `clickhouse.appDb` / `appUser` | `kubelift` / `kubelift` | Created on start |
| `clickhouse.existingSecret` | `""` | Secret with key `password` for `appUser`. Use it outside local testing |
| `clickhouse.appPassword` | `kubelift` | Used only without `existingSecret` |
| `persistence.size` / `storageClass` | `20Gi` / `gp3` | |
| `nodeSelector`, `affinity`, `tolerations` | empty | |

Ports: 8123 (HTTP) and 9000 (native) on service `<fullname>`.

```bash
kubectl create secret generic clickhouse-auth -n kubelift --from-literal=password=...
helm upgrade --install clickhouse charts/kubelift-clickhouse -n kubelift \
  --set fullnameOverride=clickhouse,clickhouse.existingSecret=clickhouse-auth
```
