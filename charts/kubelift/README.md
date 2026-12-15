# kubelift

One chart for every KubeLift client. The templates never change per client;
each environment gets its own values file.

| Service    | Image (default repository) | Port | Health                                 |
|------------|----------------------------|------|----------------------------------------|
| `api`      | `backend-api`              | 8080 | `/health`                              |
| `consumer` | `consumer`                 | 8081 | `/health` (ready), `/livez` (live)     |
| `frontend` | `frontend`                 | 80   | `/`                                    |
| `authz`    | `authz-service`            | 8000 | `/health`                              |

Each service can be turned off with `<service>.enabled: false`.

## What the client provides

The chart creates Deployments, Services, ServiceAccounts and, when enabled,
Ingresses and HPAs. It never creates Secrets. Before installing, create in the
release namespace:

1. **An image pull secret** (if the registry is private), listed in `global.imagePullSecrets`.
2. **One Secret per service**, named in `<service>.existingSecret`. Every key
   becomes an environment variable. `api` and `consumer` may share one Secret.

External dependencies: PostgreSQL, ClickHouse, Kafka (topics created up front),
and an OIDC provider (Keycloak).

### `api` / `consumer` Secret

Required in production (the API refuses to start without them):
`ENCRYPTION_KEY` (exactly 32 bytes), `KEYCLOAK_JWKS_URL`, `AUTHZ_SERVICE_URL`.
Also set `JWT_SECRET` and `JWT_EXPIRY`.

Connections:
- Postgres: `POSTGRES_HOST`, `POSTGRES_PORT`, `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_SSLMODE`
- ClickHouse: `CLICKHOUSE_HOST`, `CLICKHOUSE_PORT`, `CLICKHOUSE_PROTOCOL`, `CLICKHOUSE_TLS`, `CLICKHOUSE_DB`, `CLICKHOUSE_USER`, `CLICKHOUSE_PASSWORD`, `CLICKHOUSE_CLUSTER`, `CLICKHOUSE_REPLICATED`
- Kafka: `KAFKA_BROKERS`, `KAFKA_CONSUMER_GROUP`, `KAFKA_INSTANCE_ID`, `KAFKA_TOPIC_UPGRADE_TASKS`, `KAFKA_TOPIC_UPGRADE_EVENTS`, `KAFKA_TOPIC_EXECUTION_LOGS`, `KAFKA_TOPIC_SYSTEM_EVENTS`, `KAFKA_UPGRADE_TASKS_PARTITIONS` (TLS: `KAFKA_TLS_*`)
- Keycloak: `KEYCLOAK_ENABLED`, `KEYCLOAK_URL`, `KEYCLOAK_REALM`, `KEYCLOAK_ISSUER`, `KEYCLOAK_CLIENT_ID`, `KEYCLOAK_CLIENT_SECRET`
- Server: `SERVER_ENV`, `SERVER_HOST`, `SERVER_PORT` (8080), `CONSUMER_PORT` (8081), `CORS_ALLOWED_ORIGINS`, `LOG_LEVEL`, `LOG_FORMAT`

Optional tuning: `PRECHECK_*`, `HEALTH_SCAN_*`, `CLUSTER_STATUS_*`, `OTEL_*`, `WS_*`, `DOCS_MEDIA_*`.

If you change `SERVER_PORT` or `CONSUMER_PORT`, set the matching `containerPort`.

### `frontend` Secret

Written into the app when the container starts:
`VITE_API_BASE_URL`, `VITE_AUTHZ_URL`, `VITE_KEYCLOAK_URL`, `VITE_KEYCLOAK_REALM`,
`VITE_KEYCLOAK_CLIENT_ID`, `VITE_SKIP_AUTH`, `VITE_ONBOARDING_ENABLED`,
`VITE_SIDEBAR_SECTION`, `VITE_CLUSTERSIDEBAR_SECTION`, `VITE_ENABLE_CHAT_ENGINE`, `VITE_API_MCP_URL`.

These end up in the browser, so they must not hold anything secret beyond
public URLs and client IDs.

### `authz` Secret

Required: `POSTGRES_PASSWORD`, `OIDC_ISSUER_URL`, `OIDC_CLIENT_ID`.
Usual: `POSTGRES_HOST`, `POSTGRES_PORT`, `POSTGRES_USER`, `AUTH_DB_NAME`,
`ALLOWED_ORIGINS`, `SUPER_ADMIN_EMAIL`, `DEFAULT_ROLE_NAME`, `GROUPS_CLAIM_NAME`,
`PERMISSION_PREFIX`, `ENVIRONMENT`, `LOG_LEVEL`, `RATE_LIMIT_DEFAULT`,
`DB_POOL_SIZE`, `DB_MAX_OVERFLOW`.

authz runs `alembic upgrade head` on every start, so it stays at 1 replica.
The chart refuses `authz.replicas > 1` and authz autoscaling.

## Install for a new client

Keep a values file per client environment in the client's own repo. The minimum:

```yaml
global:
  imageRegistry: registry.example.com/kubelift
  imagePullSecrets: [regcred]
api:
  image: {tag: "1.0.0"}
  existingSecret: kubelift-backend
consumer:
  image: {tag: "1.0.0"}
  existingSecret: kubelift-backend
frontend:
  image: {tag: "1.0.0"}
  existingSecret: kubelift-frontend
  ingress:
    enabled: true
    className: nginx
    hosts: [{host: kubelift.example.com}]
authz:
  image: {tag: "1.0.0"}
  existingSecret: kubelift-authz
```

```sh
helm upgrade --install kubelift ./charts/kubelift -n <namespace> -f values-<client>-<env>.yaml
```

Install fails early, with a message, when an image tag or `existingSecret` is
missing. Image tags have no default: pin a version.

## Adopting resources that were applied with kubectl

Deployment selectors cannot change. The chart's selector is `app: <name>` plus
`<service>.selectorLabels`, so set `name` and `selectorLabels` to the live values
and mark the existing objects as Helm's:

```sh
NS=kubelift; REL=kubelift
for r in deploy/<name> svc/<name>; do   # repeat per service
  kubectl -n $NS label    $r app.kubernetes.io/managed-by=Helm --overwrite
  kubectl -n $NS annotate $r meta.helm.sh/release-name=$REL meta.helm.sh/release-namespace=$NS --overwrite
done
```

Preview first, then install:

```sh
helm template $REL ./charts/kubelift -n $NS -f <values> | kubectl diff -n $NS --server-side --force-conflicts --field-manager=helm -f -
```

Stop the old kubectl pipeline before switching, or the two will overwrite each other.
