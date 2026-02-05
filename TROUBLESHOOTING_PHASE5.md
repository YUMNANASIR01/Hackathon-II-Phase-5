# Phase V Troubleshooting Guide

## Common Issues and Solutions

---

## 1. Cluster Issues

### Issue: Cannot connect to OKE cluster

**Symptoms:**
```bash
$ kubectl get nodes
Unable to connect to the server: dial tcp: lookup xxx on xxx: no such host
```

**Solutions:**

1. **Verify kubeconfig:**
```bash
# Check current context
kubectl config current-context

# List all contexts
kubectl config get-contexts

# Switch context if needed
kubectl config use-context <context-name>
```

2. **Regenerate kubeconfig:**
```bash
oci ce cluster create-kubeconfig \
  --cluster-id <cluster-ocid> \
  --file $HOME/.kube/config \
  --region <your-region> \
  --token-version 2.0.0 \
  --overwrite
```

3. **Check OCI CLI configuration:**
```bash
oci iam region list
# If this fails, reconfigure OCI CLI
oci setup config
```

### Issue: Nodes not ready

**Symptoms:**
```bash
$ kubectl get nodes
NAME                        STATUS     ROLES   AGE   VERSION
oke-node-pool-1-xxxxx       NotReady   node    5m    v1.28.2
```

**Solutions:**

1. **Check node status:**
```bash
kubectl describe node <node-name>
```

2. **Check node logs (via OCI Console):**
   - Navigate to: Compute > Instances
   - Find the node instance
   - Check console logs

3. **Restart node (if needed):**
```bash
# Via OCI Console: Compute > Instances > Reboot
```

---

## 2. Kafka Issues

### Issue: Kafka cluster not ready

**Symptoms:**
```bash
$ kubectl get kafka -n kafka
NAME         DESIRED KAFKA REPLICAS   DESIRED ZK REPLICAS   READY
todo-kafka   1                        1                     False
```

**Solutions:**

1. **Check Strimzi operator logs:**
```bash
kubectl logs -f deployment/strimzi-cluster-operator -n kafka
```

2. **Check Kafka pod status:**
```bash
kubectl get pods -n kafka
kubectl describe pod todo-kafka-kafka-0 -n kafka
```

3. **Check resource availability:**
```bash
kubectl top nodes
# If nodes are out of resources, scale down other deployments
```

4. **Delete and recreate Kafka cluster:**
```bash
kubectl delete kafka todo-kafka -n kafka
kubectl apply -f k8s/kafka/kafka-cluster.yaml
```

### Issue: Kafka topics not created

**Symptoms:**
```bash
$ kubectl get kafkatopics -n kafka
No resources found in kafka namespace.
```

**Solutions:**

1. **Wait for Kafka to be ready first:**
```bash
kubectl wait kafka/todo-kafka --for=condition=Ready --timeout=600s -n kafka
```

2. **Manually create topics:**
```bash
kubectl apply -f k8s/kafka/kafka-topics.yaml
```

3. **Verify topics via Kafka CLI:**
```bash
kubectl exec -it todo-kafka-kafka-0 -n kafka -- \
  bin/kafka-topics.sh --list --bootstrap-server localhost:9092
```

### Issue: Cannot produce/consume messages

**Symptoms:**
- Application logs show Kafka connection errors
- Events not being processed

**Solutions:**

1. **Test Kafka connectivity:**
```bash
# From within cluster
kubectl run kafka-test --rm -it --restart=Never \
  --image=confluentinc/cp-kafka:latest \
  --namespace=kafka \
  -- bash

# Inside pod:
kafka-console-producer --broker-list todo-kafka-kafka-bootstrap:9092 --topic test
kafka-console-consumer --bootstrap-server todo-kafka-kafka-bootstrap:9092 --topic test --from-beginning
```

2. **Check Kafka broker logs:**
```bash
kubectl logs -f todo-kafka-kafka-0 -n kafka
```

3. **Verify Dapr Pub/Sub component:**
```bash
kubectl get component kafka-pubsub -n todo-app -o yaml
```

---

## 3. Dapr Issues

### Issue: Dapr not installed

**Symptoms:**
```bash
$ dapr status -k
Dapr is not installed in your cluster
```

**Solutions:**

1. **Install Dapr:**
```bash
dapr init -k --wait --timeout 300
```

2. **Verify installation:**
```bash
kubectl get pods -n dapr-system
```

### Issue: Dapr sidecar not injecting

**Symptoms:**
- Pods only have 1 container instead of 2
- No `daprd` container

**Solutions:**

1. **Check pod annotations:**
```bash
kubectl get pod <pod-name> -n todo-app -o yaml | grep dapr
```

Expected annotations:
```yaml
annotations:
  dapr.io/enabled: "true"
  dapr.io/app-id: "backend-service"
  dapr.io/app-port: "8000"
```

2. **Verify Dapr sidecar injector is running:**
```bash
kubectl get pods -n dapr-system -l app=dapr-sidecar-injector
```

3. **Restart deployment:**
```bash
kubectl rollout restart deployment/todo-backend -n todo-app
```

### Issue: Dapr component not found

**Symptoms:**
```
Error: component kafka-pubsub not found
```

**Solutions:**

1. **Check components:**
```bash
kubectl get components -n todo-app
```

2. **Apply components:**
```bash
kubectl apply -f k8s/dapr/ -n todo-app
```

3. **Check component logs:**
```bash
kubectl logs -l app=dapr-operator -n dapr-system
```

### Issue: Dapr Pub/Sub not working

**Symptoms:**
- Events not being published/consumed
- Dapr logs show connection errors

**Solutions:**

1. **Test Pub/Sub manually:**
```bash
# Get backend pod name
BACKEND_POD=$(kubectl get pods -n todo-app -l app=todo-backend -o jsonpath='{.items[0].metadata.name}')

# Publish test event
kubectl exec -n todo-app $BACKEND_POD -c backend -- \
  curl -X POST http://localhost:3500/v1.0/publish/kafka-pubsub/task-events \
  -H "Content-Type: application/json" \
  -d '{"test":"data"}'
```

2. **Check Dapr sidecar logs:**
```bash
kubectl logs -f $BACKEND_POD -c daprd -n todo-app
```

3. **Verify Kafka connectivity from Dapr:**
```bash
# Check if Dapr can reach Kafka
kubectl logs -f $BACKEND_POD -c daprd -n todo-app | grep kafka
```

---

## 4. Application Issues

### Issue: Pods in CrashLoopBackOff

**Symptoms:**
```bash
$ kubectl get pods -n todo-app
NAME                            READY   STATUS             RESTARTS   AGE
todo-backend-xxxxx-xxxxx        1/2     CrashLoopBackOff   5          5m
```

**Solutions:**

1. **Check pod logs:**
```bash
kubectl logs <pod-name> -c backend -n todo-app
kubectl logs <pod-name> -c daprd -n todo-app
```

2. **Check pod events:**
```bash
kubectl describe pod <pod-name> -n todo-app
```

3. **Common causes:**
   - Database connection failure
   - Missing environment variables
   - Port conflicts
   - Out of memory

4. **Fix database connection:**
```bash
# Verify DATABASE_URL secret
kubectl get secret todo-secrets -n todo-app -o jsonpath='{.data.DATABASE_URL}' | base64 -d

# Test database connection
kubectl run psql-test --rm -it --restart=Never \
  --image=postgres:15 \
  --env="PGPASSWORD=<password>" \
  -- psql -h <host> -U <user> -d <database>
```

### Issue: Image pull errors

**Symptoms:**
```
Failed to pull image "xxx/todo-backend:v1": rpc error: code = Unknown desc = Error response from daemon: pull access denied
```

**Solutions:**

1. **Verify image exists:**
```bash
docker pull <your-dockerhub-username>/todo-backend:v1
```

2. **Create image pull secret (if using private registry):**
```bash
kubectl create secret docker-registry regcred \
  --docker-server=https://index.docker.io/v1/ \
  --docker-username=<username> \
  --docker-password=<password> \
  --docker-email=<email> \
  -n todo-app

# Update deployment to use secret
kubectl patch deployment todo-backend -n todo-app \
  -p '{"spec":{"template":{"spec":{"imagePullSecrets":[{"name":"regcred"}]}}}}'
```

3. **Use correct image name:**
```bash
# Update deployment
kubectl set image deployment/todo-backend \
  backend=<your-dockerhub-username>/todo-backend:v1 \
  -n todo-app
```

### Issue: LoadBalancer external IP pending

**Symptoms:**
```bash
$ kubectl get svc todo-frontend -n todo-app
NAME            TYPE           CLUSTER-IP     EXTERNAL-IP   PORT(S)
todo-frontend   LoadBalancer   10.96.xxx.xxx  <pending>     80:xxxxx/TCP
```

**Solutions:**

1. **Wait (Oracle Cloud can take 2-3 minutes):**
```bash
kubectl get svc todo-frontend -n todo-app -w
```

2. **Check service events:**
```bash
kubectl describe svc todo-frontend -n todo-app
```

3. **Verify security lists (OCI Console):**
   - Navigate to: Networking > Virtual Cloud Networks
   - Select your VCN
   - Check security lists allow ingress on port 80

4. **Use NodePort as alternative:**
```bash
kubectl patch svc todo-frontend -n todo-app \
  -p '{"spec":{"type":"NodePort"}}'

# Get NodePort
kubectl get svc todo-frontend -n todo-app
# Access via: http://<node-ip>:<node-port>
```

### Issue: Backend cannot connect to database

**Symptoms:**
```
sqlalchemy.exc.OperationalError: could not connect to server
```

**Solutions:**

1. **Verify DATABASE_URL:**
```bash
kubectl get secret todo-secrets -n todo-app -o jsonpath='{.data.DATABASE_URL}' | base64 -d
```

2. **Test connection from pod:**
```bash
kubectl exec -it <backend-pod> -c backend -n todo-app -- \
  python -c "import psycopg2; psycopg2.connect('$DATABASE_URL')"
```

3. **Check Neon database status:**
   - Login to Neon console
   - Verify database is active
   - Check connection string

4. **Verify network policies allow database access:**
```bash
kubectl get networkpolicies -n todo-app
```

---

## 5. Service Communication Issues

### Issue: Frontend cannot reach backend

**Symptoms:**
- Frontend shows connection errors
- API calls fail

**Solutions:**

1. **Verify backend service:**
```bash
kubectl get svc todo-backend -n todo-app
```

2. **Test backend from frontend pod:**
```bash
FRONTEND_POD=$(kubectl get pods -n todo-app -l app=todo-frontend -o jsonpath='{.items[0].metadata.name}')

kubectl exec -it $FRONTEND_POD -c frontend -n todo-app -- \
  curl http://todo-backend:8000/api/health
```

3. **Check network policies:**
```bash
kubectl get networkpolicies -n todo-app
```

4. **Verify Dapr service invocation:**
```bash
# Test via Dapr
kubectl exec -it $FRONTEND_POD -c frontend -n todo-app -- \
  curl http://localhost:3500/v1.0/invoke/backend-service/method/api/health
```

### Issue: Services cannot reach Kafka

**Symptoms:**
- Pub/Sub errors in logs
- Events not being published

**Solutions:**

1. **Verify Kafka service:**
```bash
kubectl get svc -n kafka
```

2. **Test Kafka connectivity:**
```bash
kubectl run kafka-test --rm -it --restart=Never \
  --image=confluentinc/cp-kafka:latest \
  --namespace=todo-app \
  -- bash

# Inside pod:
telnet todo-kafka-kafka-bootstrap.kafka.svc.cluster.local 9092
```

3. **Check DNS resolution:**
```bash
kubectl exec -it <pod-name> -c backend -n todo-app -- \
  nslookup todo-kafka-kafka-bootstrap.kafka.svc.cluster.local
```

---

## 6. Performance Issues

### Issue: Pods running out of memory

**Symptoms:**
```
OOMKilled
```

**Solutions:**

1. **Check resource usage:**
```bash
kubectl top pods -n todo-app
```

2. **Increase memory limits:**
```bash
kubectl patch deployment todo-backend -n todo-app \
  -p '{"spec":{"template":{"spec":{"containers":[{"name":"backend","resources":{"limits":{"memory":"1Gi"}}}]}}}}'
```

3. **Scale horizontally:**
```bash
kubectl scale deployment todo-backend --replicas=3 -n todo-app
```

### Issue: High CPU usage

**Solutions:**

1. **Check CPU usage:**
```bash
kubectl top pods -n todo-app
```

2. **Enable HPA (Horizontal Pod Autoscaler):**
```bash
kubectl autoscale deployment todo-backend \
  --cpu-percent=70 \
  --min=2 \
  --max=10 \
  -n todo-app
```

3. **Optimize application code:**
   - Add caching
   - Optimize database queries
   - Use connection pooling

---

## 7. Monitoring & Debugging

### Useful Commands

```bash
# View all resources
kubectl get all -n todo-app

# Check pod status
kubectl get pods -n todo-app -o wide

# View pod logs
kubectl logs -f <pod-name> -c <container-name> -n todo-app

# View previous logs (if pod restarted)
kubectl logs <pod-name> -c <container-name> --previous -n todo-app

# Execute into pod
kubectl exec -it <pod-name> -c <container-name> -n todo-app -- /bin/bash

# Port forward for local testing
kubectl port-forward svc/todo-backend 8000:8000 -n todo-app

# View events
kubectl get events -n todo-app --sort-by='.lastTimestamp'

# Describe resource
kubectl describe pod <pod-name> -n todo-app
kubectl describe svc <service-name> -n todo-app

# Check resource usage
kubectl top nodes
kubectl top pods -n todo-app

# View Dapr dashboard
dapr dashboard -k

# Check Dapr components
kubectl get components -n todo-app

# View Kafka topics
kubectl exec -it todo-kafka-kafka-0 -n kafka -- \
  bin/kafka-topics.sh --list --bootstrap-server localhost:9092
```

---

## 8. Emergency Procedures

### Complete Reset

```bash
# Delete everything
kubectl delete namespace todo-app
kubectl delete namespace kafka
dapr uninstall -k

# Reinstall
bash scripts/deploy-oke.sh
```

### Rollback Deployment

```bash
# View rollout history
kubectl rollout history deployment/todo-backend -n todo-app

# Rollback to previous version
kubectl rollout undo deployment/todo-backend -n todo-app

# Rollback to specific revision
kubectl rollout undo deployment/todo-backend --to-revision=2 -n todo-app
```

### Backup Data

```bash
# Backup database
pg_dump $DATABASE_URL > backup.sql

# Backup Kubernetes resources
kubectl get all -n todo-app -o yaml > backup-resources.yaml
```

---

## Getting Help

1. **Check logs first:**
   ```bash
   kubectl logs -f <pod-name> -n todo-app
   ```

2. **Run test script:**
   ```bash
   bash scripts/test-deployment.sh
   ```

3. **Check documentation:**
   - ORACLE_DEPLOYMENT_GUIDE.md
   - QUICK_START_PHASE5.md
   - ARCHITECTURE_PHASE5.md

4. **Community resources:**
   - Oracle Cloud Docs: https://docs.oracle.com/en-us/iaas/Content/ContEng/home.htm
   - Dapr Discord: https://discord.com/invite/ptHhX6jc34
   - Strimzi Slack: https://slack.cncf.io/

---

**Last Updated:** February 2, 2026
