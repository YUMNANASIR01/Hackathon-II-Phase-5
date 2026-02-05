# Phase V Architecture Overview

## System Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          ORACLE KUBERNETES ENGINE (OKE)                      │
│                                                                              │
│  ┌────────────────────────────────────────────────────────────────────┐    │
│  │                        Application Namespace                        │    │
│  │                                                                      │    │
│  │  ┌──────────────┐      ┌──────────────┐      ┌──────────────┐     │    │
│  │  │   Frontend   │      │   Backend    │      │ Notification │     │    │
│  │  │   (Next.js)  │─────▶│  (FastAPI)   │      │   Service    │     │    │
│  │  │              │      │              │      │              │     │    │
│  │  │  + Dapr      │      │  + Dapr      │      │  + Dapr      │     │    │
│  │  │  Sidecar     │      │  Sidecar     │      │  Sidecar     │     │    │
│  │  └──────┬───────┘      └──────┬───────┘      └──────┬───────┘     │    │
│  │         │                     │                     │              │    │
│  │         │                     │                     │              │    │
│  │         │      ┌──────────────┴──────────────┐      │              │    │
│  │         │      │   Recurring Task Service    │      │              │    │
│  │         │      │        + Dapr Sidecar       │      │              │    │
│  │         │      └──────────────┬──────────────┘      │              │    │
│  │         │                     │                     │              │    │
│  └─────────┼─────────────────────┼─────────────────────┼──────────────┘    │
│            │                     │                     │                   │
│            │                     │                     │                   │
│  ┌─────────▼─────────────────────▼─────────────────────▼──────────────┐    │
│  │                        Dapr Control Plane                           │    │
│  │  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐          │    │
│  │  │ Operator │  │ Sidecar  │  │ Sentry   │  │Placement │          │    │
│  │  │ Injector │  │          │  │          │  │          │          │    │
│  │  └──────────┘  └──────────┘  └──────────┘  └──────────┘          │    │
│  └─────────────────────────────┬────────────────────────────────────┘    │
│                                 │                                          │
│  ┌──────────────────────────────▼─────────────────────────────────────┐    │
│  │                      Dapr Components                                │    │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐            │    │
│  │  │   Pub/Sub    │  │    State     │  │   Bindings   │            │    │
│  │  │   (Kafka)    │  │ (PostgreSQL) │  │    (Cron)    │            │    │
│  │  └──────┬───────┘  └──────┬───────┘  └──────────────┘            │    │
│  └─────────┼──────────────────┼──────────────────────────────────────┘    │
│            │                  │                                            │
│  ┌─────────▼──────────────────▼────────────────────────────────────────┐  │
│  │                      Kafka Namespace                                 │  │
│  │  ┌──────────────────────────────────────────────────────────────┐   │  │
│  │  │              Strimzi Kafka Cluster                           │   │  │
│  │  │  ┌──────────┐  ┌──────────┐  ┌──────────┐                   │   │  │
│  │  │  │  Kafka   │  │ Zookeeper│  │  Entity  │                   │   │  │
│  │  │  │  Broker  │  │          │  │ Operator │                   │   │  │
│  │  │  └──────────┘  └──────────┘  └──────────┘                   │   │  │
│  │  │                                                              │   │  │
│  │  │  Topics: task-events, reminders, task-updates,              │   │  │
│  │  │          recurring-tasks, audit-log                         │   │  │
│  │  └──────────────────────────────────────────────────────────────┘   │  │
│  └──────────────────────────────────────────────────────────────────────┘  │
│                                                                              │
│  ┌──────────────────────────────────────────────────────────────────────┐  │
│  │                    Monitoring Namespace                              │  │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐              │  │
│  │  │  Prometheus  │  │   Grafana    │  │     Loki     │              │  │
│  │  │              │  │              │  │              │              │  │
│  │  └──────────────┘  └──────────────┘  └──────────────┘              │  │
│  └──────────────────────────────────────────────────────────────────────┘  │
│                                                                              │
└──────────────────────────────────┬───────────────────────────────────────────┘
                                   │
                    ┌──────────────▼──────────────┐
                    │   External Services         │
                    │  ┌──────────────────────┐   │
                    │  │  Neon PostgreSQL     │   │
                    │  │  (Cloud Database)    │   │
                    │  └──────────────────────┘   │
                    └─────────────────────────────┘
```

## Event Flow Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          Event-Driven Architecture                           │
└─────────────────────────────────────────────────────────────────────────────┘

1. Task CRUD Operations
   ┌──────────┐    HTTP     ┌──────────┐   Dapr    ┌──────────┐
   │ Frontend │────────────▶│ Backend  │──Pub/Sub─▶│  Kafka   │
   └──────────┘             └──────────┘           └────┬─────┘
                                                         │
                                                         │ task-events
                                                         │
                            ┌────────────────────────────┴────────┐
                            │                                     │
                            ▼                                     ▼
                    ┌───────────────┐                   ┌─────────────────┐
                    │  Audit Log    │                   │ Recurring Task  │
                    │   Service     │                   │    Service      │
                    └───────────────┘                   └─────────────────┘

2. Reminder Flow
   ┌──────────┐   Create Task   ┌──────────┐   Publish    ┌──────────┐
   │  User    │────with due─────▶│ Backend  │──reminder───▶│  Kafka   │
   └──────────┘      date        └──────────┘    event     └────┬─────┘
                                                                 │
                                                                 │ reminders
                                                                 │
                                                                 ▼
                                                        ┌─────────────────┐
                                                        │  Notification   │
                                                        │    Service      │
                                                        └────────┬────────┘
                                                                 │
                                                                 ▼
                                                        ┌─────────────────┐
                                                        │  Send Email/    │
                                                        │  Push/SMS       │
                                                        └─────────────────┘

3. Recurring Task Flow
   ┌──────────┐  Complete Task  ┌──────────┐   Publish    ┌──────────┐
   │  User    │────────────────▶│ Backend  │──completed──▶│  Kafka   │
   └──────────┘                 └──────────┘    event     └────┬─────┘
                                                                │
                                                                │ task-events
                                                                │
                                                                ▼
                                                       ┌─────────────────┐
                                                       │ Recurring Task  │
                                                       │    Service      │
                                                       └────────┬────────┘
                                                                │
                                                                │ Calculate
                                                                │ next date
                                                                │
                                                                ▼
                                                       ┌─────────────────┐
                                                       │  Create New     │
                                                       │  Task Instance  │
                                                       └─────────────────┘

4. Real-time Sync
   ┌──────────┐   Update Task   ┌──────────┐   Publish    ┌──────────┐
   │ Client A │────────────────▶│ Backend  │──update─────▶│  Kafka   │
   └──────────┘                 └──────────┘    event     └────┬─────┘
                                                                │
                                                                │ task-updates
                                                                │
                                    ┌───────────────────────────┴────────┐
                                    │                                    │
                                    ▼                                    ▼
                            ┌───────────────┐                   ┌───────────────┐
                            │  WebSocket    │                   │  WebSocket    │
                            │  Service      │                   │  Service      │
                            └───────┬───────┘                   └───────┬───────┘
                                    │                                    │
                                    ▼                                    ▼
                            ┌───────────────┐                   ┌───────────────┐
                            │  Client B     │                   │  Client C     │
                            └───────────────┘                   └───────────────┘
```

## Dapr Integration

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                        Dapr Building Blocks Usage                            │
└─────────────────────────────────────────────────────────────────────────────┘

1. Pub/Sub (Kafka Abstraction)
   ┌──────────────┐                    ┌──────────────┐
   │  Backend     │                    │ Notification │
   │  Service     │                    │   Service    │
   └──────┬───────┘                    └──────▲───────┘
          │                                   │
          │ POST /v1.0/publish/               │ Subscribe via
          │ kafka-pubsub/task-events          │ /dapr/subscribe
          │                                   │
          └──────────────▶ Dapr ◀─────────────┘
                            │
                            ▼
                         Kafka

2. State Management (PostgreSQL)
   ┌──────────────┐                    ┌──────────────┐
   │  Backend     │                    │  PostgreSQL  │
   │  Service     │                    │  (Neon)      │
   └──────┬───────┘                    └──────▲───────┘
          │                                   │
          │ POST /v1.0/state/statestore       │
          │ GET /v1.0/state/statestore/key    │
          │                                   │
          └──────────────▶ Dapr ◀─────────────┘

3. Service Invocation
   ┌──────────────┐                    ┌──────────────┐
   │  Frontend    │                    │  Backend     │
   │  Service     │                    │  Service     │
   └──────┬───────┘                    └──────▲───────┘
          │                                   │
          │ POST /v1.0/invoke/                │
          │ backend-service/method/api/tasks  │
          │                                   │
          └──────────────▶ Dapr ◀─────────────┘
                       (mTLS, retry,
                        circuit breaker)

4. Bindings (Cron)
   ┌──────────────┐                    ┌──────────────┐
   │ Notification │                    │  Cron        │
   │   Service    │                    │  Scheduler   │
   └──────▲───────┘                    └──────┬───────┘
          │                                   │
          │ POST /reminder-check              │ @every 1m
          │                                   │
          └──────────────◀ Dapr ◀─────────────┘

5. Secrets Management
   ┌──────────────┐                    ┌──────────────┐
   │  Backend     │                    │ Kubernetes   │
   │  Service     │                    │   Secrets    │
   └──────┬───────┘                    └──────▲───────┘
          │                                   │
          │ GET /v1.0/secrets/                │
          │ kubernetes-secrets/DATABASE_URL   │
          │                                   │
          └──────────────▶ Dapr ◀─────────────┘
```

## Deployment Topology

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          Oracle Cloud Infrastructure                         │
│                                                                              │
│  ┌────────────────────────────────────────────────────────────────────┐    │
│  │                        Virtual Cloud Network (VCN)                  │    │
│  │                                                                      │    │
│  │  ┌──────────────────────────────────────────────────────────────┐  │    │
│  │  │                    Public Subnet                              │  │    │
│  │  │                                                                │  │    │
│  │  │  ┌──────────────────────────────────────────────────────┐    │  │    │
│  │  │  │         Load Balancer (Flexible Shape)               │    │  │    │
│  │  │  │         - Frontend: Port 80 → 3002                   │    │  │    │
│  │  │  └────────────────────┬─────────────────────────────────┘    │  │    │
│  │  │                       │                                       │  │    │
│  │  └───────────────────────┼───────────────────────────────────────┘  │    │
│  │                          │                                          │    │
│  │  ┌───────────────────────▼───────────────────────────────────────┐  │    │
│  │  │                    Private Subnet                              │  │    │
│  │  │                                                                │  │    │
│  │  │  ┌──────────────────────────────────────────────────────┐    │  │    │
│  │  │  │         OKE Worker Nodes (2x)                        │    │  │    │
│  │  │  │         Shape: VM.Standard.E2.1.Micro (Always Free)  │    │  │    │
│  │  │  │         - 1 OCPU, 1GB RAM each                       │    │  │    │
│  │  │  │                                                       │    │  │    │
│  │  │  │  Pods:                                                │    │  │    │
│  │  │  │  - Frontend (2 replicas)                             │    │  │    │
│  │  │  │  - Backend (2 replicas)                              │    │  │    │
│  │  │  │  - Notification Service (1 replica)                  │    │  │    │
│  │  │  │  - Recurring Task Service (1 replica)                │    │  │    │
│  │  │  │  - Kafka (1 broker)                                  │    │  │    │
│  │  │  │  - Zookeeper (1 instance)                            │    │  │    │
│  │  │  │  - Dapr Control Plane (4 components)                 │    │  │    │
│  │  │  └──────────────────────────────────────────────────────┘    │  │    │
│  │  │                                                                │  │    │
│  │  └────────────────────────────────────────────────────────────────┘  │    │
│  │                                                                      │    │
│  │  ┌──────────────────────────────────────────────────────────────┐  │    │
│  │  │                    NAT Gateway                                │  │    │
│  │  │                    (Outbound Internet Access)                 │  │    │
│  │  └──────────────────────────────────────────────────────────────┘  │    │
│  │                                                                      │    │
│  └────────────────────────────────────────────────────────────────────┘    │
│                                                                              │
└──────────────────────────────────┬───────────────────────────────────────────┘
                                   │
                    ┌──────────────▼──────────────┐
                    │   External Services         │
                    │  ┌──────────────────────┐   │
                    │  │  Neon PostgreSQL     │   │
                    │  │  (eu-west-2)         │   │
                    │  └──────────────────────┘   │
                    │  ┌──────────────────────┐   │
                    │  │  Docker Hub          │   │
                    │  │  (Container Images)  │   │
                    │  └──────────────────────┘   │
                    └─────────────────────────────┘
```

## Resource Allocation

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          Resource Distribution                               │
└─────────────────────────────────────────────────────────────────────────────┘

Total Available (2 nodes × VM.Standard.E2.1.Micro):
- CPU: 2 OCPUs (2000m)
- Memory: 2 GB (2048Mi)

Allocation:
┌────────────────────────┬──────────┬──────────┬──────────┐
│ Component              │ Replicas │ CPU      │ Memory   │
├────────────────────────┼──────────┼──────────┼──────────┤
│ Frontend               │    2     │ 500m     │ 512Mi    │
│ Backend                │    2     │ 500m     │ 512Mi    │
│ Notification Service   │    1     │ 200m     │ 256Mi    │
│ Recurring Task Service │    1     │ 200m     │ 256Mi    │
│ Kafka Broker           │    1     │ 500m     │ 1Gi      │
│ Zookeeper              │    1     │ 250m     │ 512Mi    │
│ Dapr Sidecars (6x)     │    -     │ 300m     │ 384Mi    │
│ Dapr Control Plane     │    4     │ 400m     │ 512Mi    │
├────────────────────────┼──────────┼──────────┼──────────┤
│ Total Requested        │    -     │ 2850m    │ 3944Mi   │
│ Total Limits           │    -     │ 5000m    │ 6Gi      │
└────────────────────────┴──────────┴──────────┴──────────┘

Note: Kubernetes will schedule pods based on requests.
Limits allow bursting when resources are available.
```

## Security Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          Security Layers                                     │
└─────────────────────────────────────────────────────────────────────────────┘

1. Network Security
   ┌──────────────────────────────────────────────────────────────┐
   │  Internet                                                     │
   └────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
   ┌──────────────────────────────────────────────────────────────┐
   │  Load Balancer (Public)                                       │
   │  - Security Lists: Allow 80, 443                             │
   │  - DDoS Protection                                            │
   └────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
   ┌──────────────────────────────────────────────────────────────┐
   │  Network Policies (Kubernetes)                                │
   │  - Default Deny All                                           │
   │  - Allow Frontend → Backend                                   │
   │  - Allow Backend → Kafka                                      │
   │  - Allow Services → Database (external)                       │
   └────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
   ┌──────────────────────────────────────────────────────────────┐
   │  Pod Security                                                 │
   │  - Non-root containers                                        │
   │  - Read-only root filesystem                                  │
   │  - No privilege escalation                                    │
   └──────────────────────────────────────────────────────────────┘

2. Authentication & Authorization
   ┌──────────────────────────────────────────────────────────────┐
   │  User Authentication                                          │
   │  - JWT tokens (Better Auth)                                   │
   │  - Token expiration: 24 hours                                 │
   │  - Refresh token rotation                                     │
   └────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
   ┌──────────────────────────────────────────────────────────────┐
   │  API Authorization                                            │
   │  - User ID from JWT                                           │
   │  - Row-level security (user_id filter)                        │
   │  - No cross-user data access                                  │
   └────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
   ┌──────────────────────────────────────────────────────────────┐
   │  Kubernetes RBAC                                              │
   │  - Service accounts per service                               │
   │  - Minimal permissions                                        │
   │  - No cluster-admin access                                    │
   └──────────────────────────────────────────────────────────────┘

3. Data Security
   ┌──────────────────────────────────────────────────────────────┐
   │  Secrets Management                                           │
   │  - Kubernetes Secrets (encrypted at rest)                     │
   │  - Dapr Secrets API                                           │
   │  - No secrets in code/images                                  │
   └────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
   ┌──────────────────────────────────────────────────────────────┐
   │  Database Security                                            │
   │  - TLS connections (sslmode=require)                          │
   │  - Connection pooling                                         │
   │  - Prepared statements (SQL injection prevention)             │
   └────────────────────────┬─────────────────────────────────────┘
                            │
                            ▼
   ┌──────────────────────────────────────────────────────────────┐
   │  Dapr mTLS                                                    │
   │  - Automatic certificate rotation                             │
   │  - Service-to-service encryption                              │
   │  - Zero-trust networking                                      │
   └──────────────────────────────────────────────────────────────┘
```

---

**Document Version:** 1.0
**Last Updated:** February 2, 2026
**Architecture Status:** Production-Ready
