# Redpanda Cloud Migration Guide

## Step 1: Create Redpanda Cloud Account

### 1.1 Sign Up
1. Go to https://redpanda.com/try-redpanda
2. Click "Start Free" or "Try Serverless"
3. Sign up with:
   - Email
   - GitHub account (recommended)
   - Google account

### 1.2 Create Serverless Cluster (FREE)
1. After login, click "Create Cluster"
2. Select **"Serverless"** tier (this is FREE)
3. Choose region closest to your OKE cluster:
   - If OKE is in `us-ashburn-1`: Select `us-east-1`
   - If OKE is in `eu-frankfurt-1`: Select `eu-central-1`
   - If OKE is in `ap-mumbai-1`: Select `ap-south-1`
4. Name your cluster: `todo-app-kafka`
5. Click "Create"

**Wait 2-3 minutes for cluster provisioning**

---

## Step 2: Create Topics

### 2.1 Access Cluster Console
1. Click on your cluster name
2. Go to "Topics" tab
3. Click "Create Topic"

### 2.2 Create Required Topics

Create these 5 topics (one by one):

#### Topic 1: task-events
- **Name**: `task-events`
- **Partitions**: 3
- **Retention**: 7 days (168 hours)
- **Cleanup Policy**: delete

#### Topic 2: reminders
- **Name**: `reminders`
- **Partitions**: 2
- **Retention**: 7 days
- **Cleanup Policy**: delete

#### Topic 3: task-updates
- **Name**: `task-updates`
- **Partitions**: 3
- **Retention**: 1 day (24 hours)
- **Cleanup Policy**: delete

#### Topic 4: recurring-tasks
- **Name**: `recurring-tasks`
- **Partitions**: 2
- **Retention**: 7 days
- **Cleanup Policy**: delete

#### Topic 5: audit-log
- **Name**: `audit-log`
- **Partitions**: 3
- **Retention**: 30 days (720 hours)
- **Cleanup Policy**: delete

---

## Step 3: Get Connection Details

### 3.1 Get Bootstrap Servers
1. In Redpanda Console, go to "Overview" tab
2. Copy the **Bootstrap Servers** URL
   - Example: `seed-abc123.cloud.redpanda.com:9092`

### 3.2 Create SASL Credentials
1. Go to "Security" tab
2. Click "Create User" or "Create SASL Credentials"
3. Username: `todo-app-user`
4. Click "Generate Password"
5. **IMPORTANT**: Copy and save:
   - Username: `todo-app-user`
   - Password: `<generated-password>`
   - SASL Mechanism: `SCRAM-SHA-256`

**Save these credentials securely!**

---

## Step 4: Update Kubernetes Secrets

### 4.1 Create Redpanda Credentials Secret

```bash
# Replace with your actual values
BOOTSTRAP_SERVERS="seed-abc123.cloud.redpanda.com:9092"
SASL_USERNAME="todo-app-user"
SASL_PASSWORD="your-generated-password"

# Create Kubernetes secret
kubectl create secret generic redpanda-credentials \
  --from-literal=bootstrap-servers="$BOOTSTRAP_SERVERS" \
  --from-literal=sasl-username="$SASL_USERNAME" \
  --from-literal=sasl-password="$SASL_PASSWORD" \
  -n todo-app
```

### 4.2 Verify Secret
```bash
kubectl get secret redpanda-credentials -n todo-app -o yaml
```

---

## Step 5: Update Dapr Kafka Component

### 5.1 Backup Current Configuration
```bash
cp k8s/dapr/pubsub.yaml k8s/dapr/pubsub.yaml.backup
```

### 5.2 Update pubsub.yaml

Edit `k8s/dapr/pubsub.yaml`:

```yaml
apiVersion: dapr.io/v1alpha1
kind: Component
metadata:
  name: kafka-pubsub
  namespace: todo-app
spec:
  type: pubsub.kafka
  version: v1
  metadata:
  # Redpanda Cloud Bootstrap Servers
  - name: brokers
    secretKeyRef:
      name: redpanda-credentials
      key: bootstrap-servers

  # SASL Authentication
  - name: authType
    value: "password"

  - name: saslUsername
    secretKeyRef:
      name: redpanda-credentials
      key: sasl-username

  - name: saslPassword
    secretKeyRef:
      name: redpanda-credentials
      key: sasl-password

  - name: saslMechanism
    value: "SCRAM-SHA-256"

  # TLS Configuration (Redpanda Cloud requires TLS)
  - name: authRequired
    value: "true"

  - name: maxMessageBytes
    value: "1048576"  # 1MB

  - name: consumerGroup
    value: "todo-app-group"

  # Consumer configuration
  - name: initialOffset
    value: "newest"

  - name: sessionTimeout
    value: "30000"

  - name: heartbeatInterval
    value: "3000"
```

### 5.3 Apply Updated Configuration
```bash
kubectl apply -f k8s/dapr/pubsub.yaml
```

---

## Step 6: Remove Strimzi Kafka (Free Up Resources)

### 6.1 Delete Kafka Resources
```bash
# Delete Kafka topics
kubectl delete -f k8s/kafka/kafka-topics.yaml -n kafka

# Delete Kafka cluster
kubectl delete -f k8s/kafka/kafka-cluster.yaml -n kafka

# Wait for resources to be deleted (2-3 minutes)
kubectl get pods -n kafka --watch
```

### 6.2 Delete Kafka Namespace (Optional)
```bash
# Once all pods are terminated
kubectl delete namespace kafka
```

### 6.3 Uninstall Strimzi Operator (Optional)
```bash
kubectl delete -f 'https://strimzi.io/install/latest?namespace=kafka'
```

**Result**: You've freed up ~750m CPU and ~1.5Gi RAM!

---

## Step 7: Restart Application Pods

### 7.1 Restart All Pods to Pick Up New Configuration
```bash
# Restart backend
kubectl rollout restart deployment todo-backend -n todo-app

# Restart notification service
kubectl rollout restart deployment notification-service -n todo-app

# Restart recurring task service
kubectl rollout restart deployment recurring-task-service -n todo-app

# Wait for rollout to complete
kubectl rollout status deployment todo-backend -n todo-app
kubectl rollout status deployment notification-service -n todo-app
kubectl rollout status deployment recurring-task-service -n todo-app
```

### 7.2 Verify Pods are Running
```bash
kubectl get pods -n todo-app
```

All pods should show `2/2 READY` (app + Dapr sidecar)

---

## Step 8: Test the Integration

### 8.1 Check Dapr Component Status
```bash
# Check if Dapr loaded the Kafka component
kubectl logs -l app=todo-backend -c daprd -n todo-app | grep kafka
```

You should see: `component loaded: kafka-pubsub`

### 8.2 Test Publishing to Kafka
```bash
# Port-forward to backend
kubectl port-forward svc/todo-backend 8000:8000 -n todo-app

# In another terminal, create a task (this publishes to Kafka)
curl -X POST http://localhost:8000/api/tasks/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_JWT_TOKEN" \
  -d '{
    "title": "Test Redpanda Integration",
    "completed": false,
    "priority": "high"
  }'
```

### 8.3 Verify in Redpanda Console
1. Go to Redpanda Console
2. Navigate to "Topics" → "task-events"
3. Click "Messages"
4. You should see the published event!

### 8.4 Check Consumer Logs
```bash
# Check notification service logs
kubectl logs -l app=notification-service -n todo-app

# Check recurring task service logs
kubectl logs -l app=recurring-task-service -n todo-app
```

You should see: `Subscriptions registered` and `Received ... event`

---

## Step 9: Monitor Redpanda Usage

### 9.1 Check Redpanda Console
1. Go to Redpanda Console → "Overview"
2. Monitor:
   - **Throughput**: Should be < 10 MB/s (free tier limit)
   - **Storage**: Should be < 10 GB (free tier limit)
   - **Messages**: Total messages in topics

### 9.2 Set Up Alerts (Optional)
1. Go to "Settings" → "Alerts"
2. Create alerts for:
   - Storage > 8 GB (80% of limit)
   - Throughput approaching limit

---

## Step 10: Update Documentation

### 10.1 Update Architecture Diagram
Your new architecture:

```
┌─────────────────────────────────────────────────────────┐
│                    Oracle Cloud (OKE)                    │
│                                                          │
│  Frontend ──▶ Backend ──▶ Dapr ──▶ Redpanda Cloud      │
│                            │                             │
│  Notification Service ◀────┘                            │
│  Recurring Task Service ◀──┘                            │
│                                                          │
│  (No more Kafka/Zookeeper pods!)                        │
└─────────────────────────────────────────────────────────┘
                              │
                              ▼
                    ┌─────────────────────┐
                    │  Redpanda Cloud     │
                    │  (Serverless/FREE)  │
                    │  - 5 topics         │
                    │  - 10 MB/s          │
                    │  - 10 GB storage    │
                    └─────────────────────┘
```

### 10.2 Update Environment Variables
Add to your `.env` or documentation:

```bash
# Redpanda Cloud Configuration
KAFKA_BOOTSTRAP_SERVERS=seed-abc123.cloud.redpanda.com:9092
KAFKA_SASL_USERNAME=todo-app-user
KAFKA_SASL_PASSWORD=your-generated-password
KAFKA_SASL_MECHANISM=SCRAM-SHA-256
```

---

## 🎉 Migration Complete!

### What You've Achieved:
- ✅ Migrated from self-hosted Kafka to Redpanda Cloud
- ✅ Freed up 40% of OKE cluster resources
- ✅ Zero cost for Kafka (Redpanda Serverless is FREE)
- ✅ Better performance and reliability
- ✅ No code changes required
- ✅ Fully managed service

### Resource Savings:
| Resource | Before | After | Saved |
|----------|--------|-------|-------|
| CPU | 2850m | 2100m | 750m (26%) |
| Memory | 3944Mi | 2432Mi | 1512Mi (38%) |
| Pods | 12+ | 8 | 4 pods |

### New Cluster Capacity:
With freed resources, you can now:
- Scale backend to 3 replicas
- Add more microservices
- Run monitoring stack (Prometheus/Grafana)
- Better handle traffic spikes

---

## 🔧 Troubleshooting

### Issue 1: Connection Refused
**Symptom**: `Failed to connect to broker`

**Solution**:
```bash
# Verify bootstrap servers
kubectl get secret redpanda-credentials -n todo-app -o jsonpath='{.data.bootstrap-servers}' | base64 -d

# Test connection from pod
kubectl run kafka-test --rm -it --restart=Never \
  --image=edenhill/kcat:1.7.1 -- \
  -b seed-abc123.cloud.redpanda.com:9092 \
  -X security.protocol=SASL_SSL \
  -X sasl.mechanism=SCRAM-SHA-256 \
  -X sasl.username=todo-app-user \
  -X sasl.password=your-password \
  -L
```

### Issue 2: Authentication Failed
**Symptom**: `SASL authentication failed`

**Solution**:
1. Verify credentials in Redpanda Console
2. Regenerate password if needed
3. Update Kubernetes secret:
```bash
kubectl delete secret redpanda-credentials -n todo-app
# Recreate with correct credentials
```

### Issue 3: Topics Not Found
**Symptom**: `Topic 'task-events' not found`

**Solution**:
1. Verify topics exist in Redpanda Console
2. Check topic names match exactly (case-sensitive)
3. Recreate topics if needed

### Issue 4: Messages Not Being Consumed
**Symptom**: Messages in Redpanda but not consumed

**Solution**:
```bash
# Check consumer group
kubectl logs -l app=notification-service -c daprd -n todo-app | grep "consumer group"

# Verify subscription endpoint
kubectl logs -l app=notification-service -n todo-app | grep "subscribe"

# Restart pods
kubectl rollout restart deployment notification-service -n todo-app
```

---

## 📊 Cost Analysis

### Monthly Cost Breakdown:

| Service | Plan | Cost |
|---------|------|------|
| Redpanda Cloud | Serverless (Free) | $0 |
| Oracle OKE | Always Free Tier | $0 |
| Neon PostgreSQL | Free Tier | $0 |
| Docker Hub | Free Tier | $0 |
| **Total** | | **$0/month** |

### Free Tier Limits:

**Redpanda Serverless:**
- Throughput: 10 MB/s
- Storage: 10 GB
- Connections: Unlimited
- Topics: Unlimited
- Partitions: Unlimited
- Retention: Up to 30 days

**Your Usage (Estimated):**
- Throughput: ~1-2 MB/s (well within limit)
- Storage: ~500 MB - 1 GB (well within limit)
- Topics: 5 (no limit)
- Partitions: 13 total (no limit)

**Conclusion**: You'll stay within free tier limits easily!

---

## 🚀 Next Steps

1. **Monitor for 24 hours** to ensure stability
2. **Update CI/CD pipeline** to use Redpanda credentials
3. **Document the change** in your project README
4. **Consider adding more topics** for new features
5. **Set up Redpanda monitoring** in Grafana (optional)

---

## 📚 Additional Resources

- [Redpanda Cloud Documentation](https://docs.redpanda.com/docs/deploy/deployment-option/cloud/)
- [Dapr Kafka Component](https://docs.dapr.io/reference/components-reference/supported-pubsub/setup-apache-kafka/)
- [Redpanda vs Kafka Performance](https://redpanda.com/blog/kafka-vs-redpanda-performance-benchmark)

---

**Migration Status**: Ready to Execute
**Estimated Time**: 30-45 minutes
**Difficulty**: Easy
**Risk Level**: Low (can rollback to Strimzi if needed)
