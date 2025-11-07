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
echo -e "${BLUE}  Stopping Observability Framework${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Check if --clean flag is provided
CLEAN=false
if [ "$1" == "--clean" ]; then
  CLEAN=true
  echo -e "${YELLOW}Clean mode enabled - will remove all data${NC}"
  echo ""
fi

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
  echo -e "${RED}✗ Docker is not running${NC}"
  exit 1
fi

# Stop services
echo -e "${YELLOW}Stopping services...${NC}"
echo ""

if docker-compose down; then
  echo ""
  echo -e "${GREEN}✓ Services stopped${NC}"
  echo ""
  
  if [ "$CLEAN" = true ]; then
    echo -e "${YELLOW}Removing all data volumes...${NC}"
    echo ""
    
    docker volume rm tempografana_tempo-data 2>/dev/null
    docker volume rm tempografana_prometheus-data 2>/dev/null
    docker volume rm tempografana_grafana-data 2>/dev/null
    
    echo -e "${GREEN}✓ All data removed${NC}"
    echo ""
  else
    echo -e "${YELLOW}Data volumes preserved${NC}"
    echo -e "${YELLOW}Use ./scripts/stop.sh --clean to remove all data${NC}"
    echo ""
  fi
  
  echo -e "${GREEN}========================================${NC}"
  echo -e "${GREEN}  Framework stopped${NC}"
  echo -e "${GREEN}========================================${NC}"
  echo ""
  echo -e "${YELLOW}To start again:${NC}"
  echo -e "  ./scripts/start.sh"
  echo ""
else
  echo ""
  echo -e "${RED}✗ Failed to stop services${NC}"
  exit 1
fi
