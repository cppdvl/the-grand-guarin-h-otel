#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Restarting Observability Framework${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Stop services
"$SCRIPT_DIR/stop.sh"

# Wait a moment
echo -e "${YELLOW}Waiting 2 seconds...${NC}"
sleep 2
echo ""

# Start services
"$SCRIPT_DIR/start.sh"
