#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Linux Box Network Information${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Get primary IP
PRIMARY_IP=$(hostname -I | awk '{print $1}')

echo -e "${YELLOW}Primary IP Address:${NC} ${GREEN}$PRIMARY_IP${NC}"
echo ""

# Show all IPs
echo -e "${YELLOW}All IP Addresses:${NC}"
hostname -I | tr ' ' '\n' | while read -r ip; do
  if [ -n "$ip" ]; then
    echo -e "  $ip"
  fi
done

echo ""
echo -e "${YELLOW}Access services from Mac:${NC}"
echo ""
echo -e "  ${BLUE}Grafana:${NC}      http://$PRIMARY_IP:3000"
echo -e "  ${BLUE}Prometheus:${NC}   http://$PRIMARY_IP:9090"
echo -e "  ${BLUE}Tempo:${NC}        http://$PRIMARY_IP:3200"
echo ""
echo -e "${YELLOW}OTLP Endpoints:${NC}"
echo ""
echo -e "  ${BLUE}HTTP:${NC}         http://$PRIMARY_IP:4318"
echo -e "  ${BLUE}gRPC:${NC}         $PRIMARY_IP:4317"
echo ""
