# kubelift-postgres

Single-instance PostgreSQL 16 for KubeLift. Installs into the release namespace.

| Value | Default | Notes |
| --- | --- | --- |
| `image.registry` / `repository` / `tag` | `docker.io` / `library/postgres` / `16.3` | |
| `postgresql.database` / `user` | `postgres` / `postgres` | Created on first start |
| `postgresql.existingSecret` | `""` | Secret with key `password`. When set, the chart creates no Secret |
| `postgresql.password` | `""` | Used only without `existingSecret` |
| `postgresql.pgdata` | `/var/lib/postgresql/data/pgdata` | Subdirectory, because an ext4 volume root holds `lost+found` |
| `persistence.size` / `storageClass` | `20Gi` / `""` | |
| `nodeSelector`, `affinity`, `tolerations` | empty | |

The service is `<fullname>:5432`. The chart creates one database; create the
others (and their owners) after install.

```bash
kubectl create secret generic postgres-admin -n kubelift --from-literal=password=...
helm upgrade --install postgres charts/kubelift-postgres -n kubelift \
  --set fullnameOverride=postgres,postgresql.existingSecret=postgres-admin
```
