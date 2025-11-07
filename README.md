# Observability Framework (Tempo + Grafana + Prometheus)

A complete observability stack for distributed tracing, metrics, and visualization.

## What's Included

- **Grafana**: Visualization and dashboards
- **Tempo**: Distributed tracing backend
- **Prometheus**: Metrics collection and storage
- **Pre-configured datasources**: Everything connected out of the box
- **Sample trace generator**: Test your setup immediately

## Quick Start

See [QUICKSTART.md](QUICKSTART.md) for a 5-minute getting started guide.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                         Your App                             │
│                  (sends traces via OTLP)                     │
└────────────────────┬────────────────────────────────────────┘
                     │
                     │ HTTP/gRPC (port 4318/4317)
                     │
         ┌───────────▼───────────┐
         │       Tempo           │
         │  (Trace Storage)      │
         └───────────┬───────────┘
                     │
                     │ Query API (port 3200)
                     │
         ┌───────────▼───────────┐
         │      Grafana          │
         │  (Visualization)      │
         └───────────────────────┘
              Browser (port 3000)
```

## Installation

### Prerequisites

- Docker and Docker Compose
- Linux box accessible from your Mac
- Ports 3000, 3200, 4317, 4318, 9090 available

### Setup

```bash
cd {repo-root-folder}
./scripts/start.sh
```

## Usage

### Starting Services

```bash
./scripts/start.sh
```

### Stopping Services

```bash
# Stop containers but keep data
./scripts/stop.sh

# Stop and remove all data
./scripts/stop.sh --clean
```

### Restarting Services

```bash
./scripts/restart.sh
```

### Health Check

```bash
./scripts/health-check.sh
```

### Listing Traces

```bash
# List all recent traces
./scripts/list-traces.sh

# List traces from specific service
./scripts/list-traces.sh -s my-service

# Show more results
./scripts/list-traces.sh -l 50

# Show all services
./scripts/list-traces.sh -a
```

## Configuration

### Tempo Configuration

Edit `tempo-config.yml` to customize:
- Trace retention
- Storage backend
- Query limits

### Grafana Provisioning

- **Datasources**: `grafana-provisioning/datasources/datasources.yml`
- **Dashboards**: Add JSON files to `grafana-provisioning/dashboards/`

### Prometheus Configuration

Edit `prometheus.yml` to add scrape targets.

## Sending Traces from Your Application

### C++ (OpenTelemetry)

```cpp
#include "OTLPConfig.h"

// Configure OTLP exporter
voex::OTLPConfig otlpConfig{"http://<linux-ip>:4318"};

// Your tracing code here
```

### Python

```python
from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.http.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor

# Configure
trace.set_tracer_provider(TracerProvider())
otlp_exporter = OTLPSpanExporter(endpoint="http://<linux-ip>:4318/v1/traces")
trace.get_tracer_provider().add_span_processor(BatchSpanProcessor(otlp_exporter))

# Use tracer
tracer = trace.get_tracer(__name__)
with tracer.start_as_current_span("my-operation"):
    # Your code here
    pass
```

### Node.js

```javascript
const { NodeTracerProvider } = require('@opentelemetry/sdk-trace-node');
const { OTLPTraceExporter } = require('@opentelemetry/exporter-trace-otlp-http');
const { BatchSpanProcessor } = require('@opentelemetry/sdk-trace-base');

const provider = new NodeTracerProvider();
const exporter = new OTLPTraceExporter({
  url: 'http://<linux-ip>:4318/v1/traces',
});

provider.addSpanProcessor(new BatchSpanProcessor(exporter));
provider.register();

// Use tracer
const tracer = provider.getTracer('my-app');
const span = tracer.startSpan('my-operation');
// Your code here
span.end();
```

## Accessing Services

Replace `<linux-ip>` with your Linux box IP (use `./scripts/get-ip.sh`):

- **Grafana**: http://&lt;linux-ip&gt;:3000
  - Default credentials: admin/admin
- **Tempo API**: http://&lt;linux-ip&gt;:3200
- **Prometheus**: http://&lt;linux-ip&gt;:9090
- **OTLP HTTP**: http://&lt;linux-ip&gt;:4318
- **OTLP gRPC**: &lt;linux-ip&gt;:4317

## Testing with Sample Trace Generator

```bash
cd {repo-root-folder}
make
./trace-generator
```

This generates sample traces every 2 seconds that you can view in Grafana.

## Viewing Traces in Grafana

1. Open Grafana: http://&lt;linux-ip&gt;:3000
2. Click **Explore** (compass icon)
3. Select **Tempo** datasource
4. Click **Search** tab
5. Filter by service name, duration, etc.
6. Click **Run query**
7. Click any trace to see detailed span view

## Advanced Queries with TraceQL

TraceQL is Tempo's query language for powerful trace filtering:

```traceql
# Find slow traces
{duration > 500ms}

# Find traces with errors
{status = error}

# Find traces from specific service
{service.name = "my-service"}

# Complex queries
{service.name = "my-service" && span.http.status_code >= 400}
```

## Troubleshooting

### Services won't start

```bash
# Check if ports are in use
sudo netstat -tulpn | grep -E '(3000|3200|4317|4318|9090)'

# Check Docker logs
docker-compose logs grafana
docker-compose logs tempo
docker-compose logs prometheus
```

### Can't access from Mac

```bash
# Check firewall
sudo ufw status

# Open required ports
sudo ufw allow 3000/tcp
sudo ufw allow 3200/tcp
sudo ufw allow 4317/tcp
sudo ufw allow 4318/tcp
sudo ufw allow 9090/tcp
```

### No traces showing in Grafana

- Wait 5-10 seconds (traces are batched)
- Check trace generator is running
- Verify OTLP endpoint URL is correct
- Check Tempo logs: `docker-compose logs tempo`
- Verify datasource configuration in Grafana

### Traces not persisting after restart

- Don't use `./scripts/stop.sh --clean`
- Check Docker volumes: `docker volume ls`
- Verify `tempo-data` volume exists

## Data Persistence

Trace data is stored in Docker volumes:
- `tempo-data`: Tempo trace storage
- `prometheus-data`: Prometheus metrics storage
- `grafana-data`: Grafana dashboards and settings

To backup data:

```bash
docker volume inspect tempo-data
docker volume inspect prometheus-data
docker volume inspect grafana-data
```

## Performance Tuning

### Tempo

Edit `tempo-config.yml`:

```yaml
# Increase trace retention
storage:
  trace:
    retention: 168h  # 7 days (default: 720h/30 days)

# Increase query limits
query_frontend:
  max_batch_size: 20  # Concurrent span lookups
```

### Resource Limits

Edit `docker-compose.yml`:

```yaml
services:
  tempo:
    mem_limit: 2g
    cpus: 2
```

## Directory Structure

```
tempografana/
├── README.md                          # This file
├── QUICKSTART.md                      # Quick start guide
├── docker-compose.yml                 # Docker services definition
├── tempo-config.yml                   # Tempo configuration
├── prometheus.yml                     # Prometheus configuration
├── grafana-provisioning/              # Grafana auto-provisioning
│   ├── datasources/
│   │   └── datasources.yml            # Pre-configured Tempo & Prometheus
│   └── dashboards/
│       ├── dashboards.yml             # Dashboard provider config
│       └── service-overview.json      # Example dashboard
├── scripts/
│   ├── start.sh                       # Start all services
│   ├── stop.sh                        # Stop services
│   ├── restart.sh                     # Restart services
│   ├── health-check.sh                # Check service health
│   ├── get-ip.sh                      # Get Linux box IP
│   └── list-traces.sh                 # List traces via API
├── trace-generator.cpp                # Sample trace generator
└── Makefile                           # Build trace generator
```

## Contributing

When adding new features:
1. Update documentation
2. Add health checks if needed
3. Test from Mac browser
4. Verify OTLP endpoints work

## License

Internal use only - Intelepeer OSS Common Libraries

## Support

For questions or issues, contact the OSS team.
