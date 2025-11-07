#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_DIR"

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Starting Observability Framework${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
  echo -e "${RED}✗ Docker is not running${NC}"
  echo -e "${YELLOW}Please start Docker and try again${NC}"
  exit 1
fi

echo -e "${GREEN}✓ Docker is running${NC}"
echo ""

# Check if services are already running
if docker-compose ps | grep -q "Up"; then
  echo -e "${YELLOW}Services are already running${NC}"
  echo -e "${YELLOW}Use ./scripts/restart.sh to restart${NC}"
  echo ""
  docker-compose ps
  exit 0
fi

# Start services
echo -e "${YELLOW}Starting services...${NC}"
echo ""

if docker-compose up -d; then
  echo ""
  echo -e "${GREEN}✓ Services started successfully${NC}"
  echo ""
  
  # Wait for services to be ready
  echo -e "${YELLOW}Waiting for services to be ready...${NC}"
  sleep 5
  
  # Get Linux box IP
  LINUX_IP=$(hostname -I | awk '{print $1}')
  
  echo ""
  echo -e "${GREEN}========================================${NC}"
  echo -e "${GREEN}  Framework is ready!${NC}"
  echo -e "${GREEN}========================================${NC}"
  echo ""
  echo -e "${YELLOW}Access from your Mac browser:${NC}"
  echo ""
  echo -e "  ${BLUE}Grafana:${NC}      http://$LINUX_IP:3000"
  echo -e "  ${BLUE}Prometheus:${NC}   http://$LINUX_IP:9090"
  echo -e "  ${BLUE}Tempo:${NC}        http://$LINUX_IP:3200"
  echo ""
  echo -e "${YELLOW}Send traces to:${NC}"
  echo -e "  ${BLUE}OTLP HTTP:${NC}    http://$LINUX_IP:4318"
  echo -e "  ${BLUE}OTLP gRPC:${NC}    $LINUX_IP:4317"
  echo ""
  echo -e "${YELLOW}Default Grafana credentials:${NC}"
  echo -e "  Username: admin"
  echo -e "  Password: admin"
  echo ""
  echo -e "${YELLOW}Next steps:${NC}"
  echo -e "  1. Open Grafana in your browser"
  echo -e "  2. Run: make && ./trace-generator"
  echo -e "  3. View traces in Grafana Explore → Tempo"
  echo ""
  echo -e "${YELLOW}Run health check:${NC}"
  echo -e "  ./scripts/health-check.sh"
  echo ""
else
  echo ""
  echo -e "${RED}✗ Failed to start services${NC}"
  echo -e "${YELLOW}Check logs with: docker-compose logs${NC}"
  exit 1
fi
