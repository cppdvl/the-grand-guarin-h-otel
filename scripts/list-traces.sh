#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Default values
SERVICE_NAME=""
LIMIT=20
SHOW_ALL=false
SHOW_COUNT=false
TRACE_ID=""
TEMPO_URL="http://localhost:3200"

# Function to show usage
show_usage() {
  echo -e "${BLUE}Usage:${NC} $0 [OPTIONS]"
  echo ""
  echo -e "${YELLOW}Options:${NC}"
  echo -e "  -s SERVICE    Filter by service name"
  echo -e "  -l LIMIT      Number of traces to show (default: 20)"
  echo -e "  -a            Show all services with traces"
  echo -e "  -c            Show trace count only"
  echo -e "  -d TRACE_ID   Show detailed trace information"
  echo -e "  -h            Show this help message"
  echo ""
  echo -e "${YELLOW}Examples:${NC}"
  echo -e "  $0                              # List 20 recent traces"
  echo -e "  $0 -s trace-generator           # List traces from trace-generator"
  echo -e "  $0 -l 50                        # List 50 recent traces"
  echo -e "  $0 -a                           # Show all services"
  echo -e "  $0 -c                           # Show trace count"
  echo -e "  $0 -d a1b2c3d4e5f6              # Show trace details"
  echo -e "  $0 -s billing-service -l 10     # Service + limit"
  echo ""
}

# Parse command line arguments
while getopts "s:l:acd:h" opt; do
  case $opt in
    s) SERVICE_NAME="$OPTARG" ;;
    l) LIMIT="$OPTARG" ;;
    a) SHOW_ALL=true ;;
    c) SHOW_COUNT=true ;;
    d) TRACE_ID="$OPTARG" ;;
    h) show_usage; exit 0 ;;
    *) show_usage; exit 1 ;;
  esac
done

# Check if Tempo is running
if ! curl -sf "$TEMPO_URL/ready" > /dev/null 2>&1; then
  echo -e "${RED}✗ Tempo is not running${NC}"
  echo -e "${YELLOW}Start services with: ./scripts/start.sh${NC}"
  exit 1
fi

# Function to format duration from microseconds
format_duration() {
  local micros=$1
  if [ -z "$micros" ] || [ "$micros" = "null" ]; then
    echo "N/A"
    return
  fi
  
  local millis=$((micros / 1000))
  if [ $millis -lt 1000 ]; then
    echo "${millis}ms"
  else
    local secs=$((millis / 1000))
    local ms=$((millis % 1000))
    echo "${secs}.${ms}s"
  fi
}

# Function to format timestamp
format_timestamp() {
  local unix_time=$1
  if [ -z "$unix_time" ] || [ "$unix_time" = "null" ]; then
    echo "N/A"
    return
  fi
  
  # Convert nanoseconds to seconds if needed
  if [ ${#unix_time} -gt 10 ]; then
    unix_time=$((unix_time / 1000000000))
  fi
  
  date -d "@$unix_time" "+%Y-%m-%d %H:%M:%S" 2>/dev/null || echo "N/A"
}

# Show detailed trace information
if [ -n "$TRACE_ID" ]; then
  echo -e "${BLUE}========================================${NC}"
  echo -e "${BLUE}  Trace Details${NC}"
  echo -e "${BLUE}========================================${NC}"
  echo ""
  
  TRACE_JSON=$(curl -sf "$TEMPO_URL/api/traces/$TRACE_ID")
  
  if [ -z "$TRACE_JSON" ]; then
    echo -e "${RED}✗ Trace not found: $TRACE_ID${NC}"
    exit 1
  fi
  
  echo "$TRACE_JSON" | jq -r '
    .batches[0].scopeSpans[0].spans[] |
    "Span: \(.name)",
    "  Duration: \(.endTimeUnixNano - .startTimeUnixNano) ns",
    "  Attributes:",
    (.attributes[]? | "    \(.key): \(.value.stringValue // .value.intValue // .value.boolValue)"),
    ""
  '
  
  exit 0
fi

# Show all services with traces
if [ "$SHOW_ALL" = true ]; then
  echo -e "${BLUE}========================================${NC}"
  echo -e "${BLUE}  Services with Traces${NC}"
  echo -e "${BLUE}========================================${NC}"
  echo ""
  
  # Use Tempo search API to get services
  SEARCH_RESULT=$(curl -sf "$TEMPO_URL/api/search?limit=$LIMIT")
  
  if [ -z "$SEARCH_RESULT" ]; then
    echo -e "${YELLOW}No traces found${NC}"
    exit 0
  fi
  
  echo "$SEARCH_RESULT" | jq -r '.traces[]?.traceID' | sort -u | while read -r trace_id; do
    if [ -n "$trace_id" ]; then
      TRACE_JSON=$(curl -sf "$TEMPO_URL/api/traces/$trace_id")
      echo "$TRACE_JSON" | jq -r '.batches[0]?.resource?.attributes[]? | select(.key=="service.name") | .value.stringValue'
    fi
  done | sort -u
  
  exit 0
fi

# Show trace count
if [ "$SHOW_COUNT" = true ]; then
  echo -e "${BLUE}========================================${NC}"
  echo -e "${BLUE}  Trace Count${NC}"
  echo -e "${BLUE}========================================${NC}"
  echo ""
  
  SEARCH_RESULT=$(curl -sf "$TEMPO_URL/api/search?limit=1000")
  
  if [ -z "$SEARCH_RESULT" ]; then
    echo -e "${YELLOW}Total traces: 0${NC}"
    exit 0
  fi
  
  COUNT=$(echo "$SEARCH_RESULT" | jq '.traces | length')
  echo -e "${YELLOW}Total traces:${NC} ${GREEN}$COUNT${NC}"
  echo ""
  
  exit 0
fi

# List traces
echo -e "${BLUE}========================================${NC}"
if [ -n "$SERVICE_NAME" ]; then
  echo -e "${BLUE}  Recent Traces from: $SERVICE_NAME${NC}"
else
  echo -e "${BLUE}  Recent Traces (All Services)${NC}"
fi
echo -e "${BLUE}========================================${NC}"
echo ""

# Build search query
SEARCH_QUERY="limit=$LIMIT"
if [ -n "$SERVICE_NAME" ]; then
  SEARCH_QUERY="$SEARCH_QUERY&tags=service.name=$SERVICE_NAME"
fi

# Query Tempo
SEARCH_RESULT=$(curl -sf "$TEMPO_URL/api/search?$SEARCH_QUERY")

if [ -z "$SEARCH_RESULT" ]; then
  echo -e "${YELLOW}No traces found${NC}"
  exit 0
fi

# Parse and display results
TRACE_COUNT=$(echo "$SEARCH_RESULT" | jq '.traces | length')

if [ "$TRACE_COUNT" -eq 0 ]; then
  echo -e "${YELLOW}No traces found${NC}"
  exit 0
fi

echo -e "${GREEN}Found $TRACE_COUNT trace(s):${NC}"
echo ""

# Print header
printf "%-4s %-36s %-12s %-20s %-10s\n" "#" "Trace ID" "Duration" "Start Time" "Spans"
echo "────────────────────────────────────────────────────────────────────────────────"

# Print traces
echo "$SEARCH_RESULT" | jq -r '.traces[] | @json' | head -n "$LIMIT" | nl -w3 -s' ' | while read -r num trace_json; do
  TRACE_ID=$(echo "$trace_json" | jq -r '.traceID')
  DURATION=$(echo "$trace_json" | jq -r '.rootTraceDurationMs // 0')
  START_TIME=$(echo "$trace_json" | jq -r '.startTimeUnixNano // 0')
  SPAN_COUNT=$(echo "$trace_json" | jq -r '.spanSet.spans | length')
  
  # Format values
  DURATION_FMT=$(format_duration $((DURATION * 1000)))
  TIME_FMT=$(format_timestamp "$START_TIME")
  TRACE_ID_SHORT="${TRACE_ID:0:16}...${TRACE_ID: -8}"
  
  printf "%-4s %-36s %-12s %-20s %-10s\n" "$num" "$TRACE_ID_SHORT" "$DURATION_FMT" "$TIME_FMT" "$SPAN_COUNT"
done

echo ""
echo -e "${YELLOW}View trace details:${NC}"
echo -e "  $0 -d <trace-id>"
echo ""
