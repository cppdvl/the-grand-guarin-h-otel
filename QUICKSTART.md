# Quick Start Guide

Get up and running with the observability framework in 5 minutes.

## Step 1: Start the Framework

```bash
cd {repo_root_folder} 
./scripts/start.sh
```

## Step 2: Get Your Linux Box IP

```bash
./scripts/get-ip.sh
```

Example output:
```
Primary IP Address: 192.168.1.100
```

## Step 3: Open Grafana in Your Mac Browser

```
http://192.168.1.100:3000
```

(Replace `192.168.1.100` with your actual Linux box IP)

## Step 4: Generate Sample Traces

```bash
make
./trace-generator
```

## Step 5: View Traces in Grafana

1. In Grafana, click **Explore** (compass icon)
2. Select **Tempo** datasource
3. Click **Search** tab
4. Service name: `trace-generator`
5. Click **Run query**
6. Click any trace to see details

## List All Registered Traces

### Method 1: Using the List Traces Script (Easiest)

Use the built-in script to list traces without dealing with curl:

```bash
# List all recent traces
./scripts/list-traces.sh

# List traces from a specific service
./scripts/list-traces.sh -s trace-generator

# Show more traces (default is 20)
./scripts/list-traces.sh -l 50

# List all services with traces
./scripts/list-traces.sh -a

# Show trace count
./scripts/list-traces.sh -c

# Show detailed trace information
./scripts/list-traces.sh -d <trace-id>

# Filter by service and limit results
./scripts/list-traces.sh -s billing-service -l 10

# Show help
./scripts/list-traces.sh -h
```

**Example Output:**
```
========================================
  Recent Traces (All Services)
========================================

Found 15 trace(s):

#   Trace ID                            Duration    Start Time           Spans     
────────────────────────────────────────────────────────────────────────────────
1   a1b2c3d4...xyz12345                250ms       2025-11-05 14:30:22  4         
2   e5f6g7h8...abc67890                189ms       2025-11-05 14:30:20  4         
3   i9j0k1l2...def45678                312ms       2025-11-05 14:30:18  4         
```

### Method 2: Using Grafana UI

1. In Grafana, go to **Explore** (compass icon)
2. Select **Tempo** datasource
3. Click **Search** tab
4. Leave filters empty or add specific filters:
   - **Service Name**: Filter by service (e.g., `trace-generator`, `billing-service`)
   - **Span Name**: Filter by operation (e.g., `http-request`, `database-query`)
   - **Min Duration**: Find slow operations
   - **Max Duration**: Find fast operations
5. Click **Run query** to see all matching traces
6. Sort by **Start Time** to see most recent traces first

### Method 3: Using TraceQL (Advanced)

1. In Grafana Explore, select **Tempo** datasource
2. Click **TraceQL** tab
3. Enter queries:

```traceql
# All traces from trace-generator
{service.name="trace-generator"}

# Traces with specific operations
{service.name="trace-generator" && name="http-request"}

# Slow traces (over 500ms)
{service.name="trace-generator" && duration > 500ms}

# Traces with database operations
{span.db.system="postgresql"}

# Traces with errors
{status=error}
```

4. Click **Run query**

### Expected Output

After running the trace generator, you should see:
- Multiple traces listed in Grafana (refreshing every 2 seconds)
- Each trace shows:
  - **Trace ID**: Unique identifier
  - **Start Time**: When the trace began
  - **Duration**: How long the operation took
  - **Service**: `trace-generator`
  - **Spans**: Number of operations (typically 4-5 per trace)

### Tips

- **Refresh**: Traces appear within 2-5 seconds due to batching
- **Time Range**: Adjust the time range in Grafana (top-right) to see older traces
- **Filters**: Combine multiple filters to narrow down specific traces
- **Service Graph**: Click the **Service Graph** tab in Tempo to see service dependencies

## Done! 🎉

You now have:
- ✅ Grafana running and accessible from Mac
- ✅ Tempo collecting traces
- ✅ Prometheus collecting metrics
- ✅ Sample traces being generated

## Access URLs

Replace `<linux-ip>` with your actual IP:

- **Grafana**: `http://<linux-ip>:3000`
- **Prometheus**: `http://<linux-ip>:9090`
- **Tempo API**: `http://<linux-ip>:3200`

## Send Traces from Your App

```cpp
voex::OTLPConfig otlpConfig{"http://<linux-ip>:4318"};
```

## Health Check

```bash
./scripts/health-check.sh
```

## Stop the Framework

```bash
# Stop but keep data
./scripts/stop.sh

# Stop and delete all data
./scripts/stop.sh --clean

# Restart services
./scripts/restart.sh
```

## Troubleshooting

**Can't access from Mac?**
```bash
# Check firewall
sudo ufw status

# Allow ports if needed
sudo ufw allow 3000/tcp
sudo ufw allow 4318/tcp
```

**No traces showing?**
- Wait 5 seconds (traces are batched)
- Check trace generator is running
- Verify OTLP endpoint is correct

---

For detailed documentation, see [README.md](README.md)


