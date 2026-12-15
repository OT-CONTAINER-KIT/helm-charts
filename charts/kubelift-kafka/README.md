# kubelift-kafka

Apache Kafka 3.7 in KRaft mode (one broker that is also the controller, no
ZooKeeper) for KubeLift. Installs into the release namespace.

| Value | Default | Notes |
| --- | --- | --- |
| `image.registry` / `repository` / `tag` | `docker.io` / `apache/kafka` / `3.7.0` | |
| `persistence.size` / `storageClass` | `5Gi` / `gp3` | Data in `/var/lib/kafka/data/logs` on the volume |
| `topics` | the four KubeLift topics | Created by a post-install/post-upgrade hook; existing topics are left alone |
| `nodeSelector`, `affinity`, `tolerations` | empty | |

Bootstrap server: `<fullname>-0.<fullname>.<namespace>.svc.cluster.local:9092`
(plaintext, in-cluster only).

```bash
helm upgrade --install kafka charts/kubelift-kafka -n kubelift \
  --set fullnameOverride=kafka --wait
```
