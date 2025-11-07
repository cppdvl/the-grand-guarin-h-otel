#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Observability Framework Health Check${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Function to check if a service is responding
check_service() {
  local service_name=$1
  local url=$2
  local timeout=5
  
  if curl -sf --max-time $timeout "$url" > /dev/null 2>&1; then
    echo -e "${GREEN}✓ $service_name is healthy${NC} - $url"
    return 0
  else
    echo -e "${RED}✗ $service_name is not responding${NC} - $url"
    return 1
  fi
}

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
  echo -e "${RED}✗ Docker is not running${NC}"
  exit 1
fi

echo -e "${GREEN}✓ Docker is running${NC}"
echo ""

# Check if containers are running
echo -e "${YELLOW}Checking Docker containers:${NC}"
echo ""

GRAFANA_RUNNING=$(docker ps --filter "name=grafana" --filter "status=running" -q)
TEMPO_RUNNING=$(docker ps --filter "name=tempo" --filter "status=running" -q)
PROMETHEUS_RUNNING=$(docker ps --filter "name=prometheus" --filter "status=running" -q)

if [ -n "$GRAFANA_RUNNING" ]; then
  echo -e "${GREEN}✓ Grafana container is running${NC}"
else
  echo -e "${RED}✗ Grafana container is not running${NC}"
fi

if [ -n "$TEMPO_RUNNING" ]; then
  echo -e "${GREEN}✓ Tempo container is running${NC}"
else
  echo -e "${RED}✗ Tempo container is not running${NC}"
fi

if [ -n "$PROMETHEUS_RUNNING" ]; then
  echo -e "${GREEN}✓ Prometheus container is running${NC}"
else
  echo -e "${RED}✗ Prometheus container is not running${NC}"
fi

echo ""
echo -e "${YELLOW}Checking service endpoints:${NC}"
echo ""

# Function to check OTLP endpoint (requires POST to /v1/traces)
check_otlp() {
  local url=$1
  local timeout=5
  
  # OTLP endpoints return 404 for GET on root, but should be connectable
  # Try to connect to the port
  if nc -z -w $timeout localhost 4318 2>/dev/null; then
    echo -e "${GREEN}✓ Tempo OTLP HTTP is healthy${NC} - $url (port 4318 open)"
    return 0
  else
    echo -e "${RED}✗ Tempo OTLP HTTP is not responding${NC} - $url"
    return 1
  fi
}

# Check services
ALL_HEALTHY=true

check_service "Grafana" "http://localhost:3000/api/health" || ALL_HEALTHY=false
check_service "Tempo" "http://localhost:3200/ready" || ALL_HEALTHY=false
check_service "Prometheus" "http://localhost:9090/-/healthy" || ALL_HEALTHY=false
check_otlp "http://localhost:4318" || ALL_HEALTHY=false

echo ""
echo -e "${YELLOW}Port bindings (accessible from Mac):${NC}"
echo ""

docker ps --format "table {{.Names}}\t{{.Ports}}" --filter "name=grafana" --filter "name=tempo" --filter "name=prometheus"

echo ""

if [ "$ALL_HEALTHY" = true ]; then
  echo -e "${GREEN}========================================${NC}"
  echo -e "${GREEN}  All services are healthy!${NC}"
  echo -e "${GREEN}========================================${NC}"
  echo ""
  
  # Get Linux box IP
  LINUX_IP=$(hostname -I | awk '{print $1}')
  
  echo -e "${YELLOW}Access from your Mac:${NC}"
  echo ""
  echo -e "  ${BLUE}Grafana:${NC}      http://$LINUX_IP:3000"
  echo -e "  ${BLUE}Tempo:${NC}        http://$LINUX_IP:3200"
  echo -e "  ${BLUE}Prometheus:${NC}   http://$LINUX_IP:9090"
  echo ""
  echo -e "${YELLOW}Send traces to:${NC}"
  echo -e "  ${BLUE}OTLP HTTP:${NC}    http://$LINUX_IP:4318"
  echo -e "  ${BLUE}OTLP gRPC:${NC}    $LINUX_IP:4317"
  echo ""
  exit 0
else
  echo -e "${RED}========================================${NC}"
  echo -e "${RED}  Some services are unhealthy${NC}"
  echo -e "${RED}========================================${NC}"
  echo ""
  echo -e "${YELLOW}Check logs with:${NC}"
  echo -e "  docker-compose logs grafana"
  echo -e "  docker-compose logs tempo"
  echo -e "  docker-compose logs prometheus"
  echo ""
  exit 1
fi



