# Redpanda Cloud - Quick Start Guide

## 🚀 5-Minute Migration

### Prerequisites
- Redpanda Cloud account (sign up at https://redpanda.com/try-redpanda)
- kubectl configured for your OKE cluster
- Existing application running with Strimzi Kafka

---

## Step 1: Create Redpanda Cluster (2 minutes)

1. **Sign up**: https://redpanda.com/try-redpanda
2. **Create Serverless Cluster** (FREE):
   - Name: `todo-app-kafka`
   - Region: Choose closest to your OKE cluster
   - Click "Create"

3. **Create Topics** (in Redpanda Console):
   ```
   task-events       (3 partitions, 7 days retention)
   reminders         (2 partitions, 7 days retention)
   task-updates      (3 partitions, 1 day retention)
   recurring-tasks   (2 partitions, 7 days retention)
   audit-log         (3 partitions, 30 days retention)
   ```

4. **Get Credentials**:
   - Go to "Security" → "Create User"
   - Username: `todo-app-user`
   - Copy the generated password
   - Copy Bootstrap Servers URL

---

## Step 2: Run Migration Script (3 minutes)

```bash
# Make script executable
chmod +x scripts/migrate-to-redpanda.sh

# Run migration
bash scripts/migrate-to-redpanda.sh
```

The script will:
1. ✅ Check prerequisites
2. ✅ Collect your Redpanda credentials
3. ✅ Create Kubernetes secret
4. ✅ Backup current configuration
5. ✅ Update Dapr component
6. ✅ Restart application pods
7. ✅ Remove Strimzi Kafka (optional)
8. ✅ Verify migration

---

## Step 3: Verify (1 minute)

```bash
# Check pods are running
kubectl get pods -n todo-app

# Check Dapr component
kubectl logs -l app=todo-backend -c daprd -n todo-app | grep kafka

# Test the application
kubectl port-forward svc/todo-frontend 3000:3000 -n todo-app
```

Visit http://localhost:3000 and create a task!

---

## 🎉 Done!

Your application is now using Redpanda Cloud!

### What Changed:
- ✅ Kafka moved to managed Redpanda Cloud
- ✅ Freed 750m CPU and 1.5Gi RAM in your cluster
- ✅ Zero cost (Redpanda Serverless is FREE)
- ✅ Better performance and reliability
- ✅ No code changes required

### Monitor Usage:
- Redpanda Console: https://cloud.redpanda.com/
- Check topics, messages, throughput
- Free tier limits: 10 MB/s, 10 GB storage

---

## 🔄 Rollback (if needed)

```bash
bash scripts/rollback-redpanda.sh
```

This will restore Strimzi Kafka from backup.

---

## 📊 Resource Comparison

| Metric | Before (Strimzi) | After (Redpanda) | Savings |
|--------|------------------|------------------|---------|
| CPU | 2850m | 2100m | 750m (26%) |
| Memory | 3944Mi | 2432Mi | 1512Mi (38%) |
| Pods | 12+ | 8 | 4 pods |
| Cost | $0 | $0 | $0 |
| Management | Manual | Managed | ∞ |

---

## 🆘 Troubleshooting

### Connection Issues
```bash
# Test connection from cluster
kubectl run kafka-test --rm -it --restart=Never \
  --image=edenhill/kcat:1.7.1 -- \
  -b YOUR_BOOTSTRAP_SERVERS \
  -X security.protocol=SASL_SSL \
  -X sasl.mechanism=SCRAM-SHA-256 \
  -X sasl.username=YOUR_USERNAME \
  -X sasl.password=YOUR_PASSWORD \
  -L
```

### Check Logs
```bash
# Backend logs
kubectl logs -l app=todo-backend -n todo-app --tail=100

# Dapr sidecar logs
kubectl logs -l app=todo-backend -c daprd -n todo-app --tail=100

# Notification service logs
kubectl logs -l app=notification-service -n todo-app --tail=100
```

### Verify Secret
```bash
kubectl get secret redpanda-credentials -n todo-app -o yaml
```

---

## 📚 Next Steps

1. **Monitor for 24 hours** to ensure stability
2. **Update documentation** with new architecture
3. **Set up alerts** in Redpanda Console
4. **Scale your application** with freed resources
5. **Add more features** using event-driven patterns

---

## 🔗 Useful Links

- [Redpanda Console](https://cloud.redpanda.com/)
- [Redpanda Docs](https://docs.redpanda.com/)
- [Dapr Kafka Component](https://docs.dapr.io/reference/components-reference/supported-pubsub/setup-apache-kafka/)
- [Full Migration Guide](./REDPANDA_MIGRATION_GUIDE.md)

---

**Migration Time**: 5 minutes
**Difficulty**: Easy
**Risk**: Low (can rollback anytime)
**Cost**: $0/month
