#!/bin/bash

# Load testing script using curl
# Requires: curl, jq (optional)

URL="http://localhost:8080/sum"
REQUESTS=10000
CONCURRENT=50

echo "Starting load test..."
echo "URL: $URL"
echo "Total requests: $REQUESTS"
echo "Concurrent: $CONCURRENT"
echo ""

# Create test payload
PAYLOAD='{"numbers":[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20]}'

# Function to send request
send_request() {
    curl -s -X POST "$URL" \
        -H "Content-Type: application/json" \
        -d "$PAYLOAD" \
        -w "%{http_code},%{time_total}\n" \
        -o /dev/null
}

export -f send_request
export URL PAYLOAD

# Run concurrent requests
echo "Running load test..."
START=$(date +%s)

seq 1 $REQUESTS | xargs -n1 -P$CONCURRENT bash -c 'send_request' > results.txt

END=$(date +%s)
DURATION=$((END - START))

# Calculate statistics
TOTAL=$(wc -l < results.txt)
SUCCESS=$(grep -c "^200," results.txt)
FAILED=$((TOTAL - SUCCESS))

echo ""
echo "=== Results ==="
echo "Duration: ${DURATION}s"
echo "Total requests: $TOTAL"
echo "Successful: $SUCCESS"
echo "Failed: $FAILED"
echo "Requests/sec: $((TOTAL / DURATION))"

# Calculate average response time
if command -v awk &> /dev/null; then
    AVG_TIME=$(awk -F',' '{sum+=$2; count++} END {print sum/count}' results.txt)
    echo "Average response time: ${AVG_TIME}s"
fi

rm results.txt
