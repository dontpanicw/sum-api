#!/bin/bash

# Quick test script to verify the API works

URL="http://localhost:8080"

echo "=== Testing Sum API ==="
echo ""

# Test 1: Health check
echo "1. Health check..."
HEALTH=$(curl -s -w "\n%{http_code}" $URL/health)
HTTP_CODE=$(echo "$HEALTH" | tail -n1)
BODY=$(echo "$HEALTH" | head -n1)

if [ "$HTTP_CODE" = "200" ]; then
    echo "   ✓ Health check passed: $BODY"
else
    echo "   ✗ Health check failed: HTTP $HTTP_CODE"
fi

echo ""

# Test 2: Simple sum
echo "2. Simple sum [1,2,3,4,5]..."
RESPONSE=$(curl -s -X POST $URL/sum \
    -H "Content-Type: application/json" \
    -d '{"numbers":[1,2,3,4,5]}')

RESULT=$(echo $RESPONSE | grep -o '"result":[0-9.]*' | cut -d: -f2)
if [ "$RESULT" = "15" ]; then
    echo "   ✓ Simple sum passed: $RESULT"
else
    echo "   ✗ Simple sum failed: expected 15, got $RESULT"
fi

echo ""

# Test 3: Large array
echo "3. Large array (100 numbers)..."
NUMBERS=$(seq -s, 1 100)
RESPONSE=$(curl -s -X POST $URL/sum \
    -H "Content-Type: application/json" \
    -d "{\"numbers\":[$NUMBERS]}")

RESULT=$(echo $RESPONSE | grep -o '"result":[0-9.]*' | cut -d: -f2)
EXPECTED=5050
if [ "$RESULT" = "$EXPECTED" ]; then
    echo "   ✓ Large array passed: $RESULT"
else
    echo "   ✗ Large array failed: expected $EXPECTED, got $RESULT"
fi

echo ""

# Test 4: Negative numbers
echo "4. Negative numbers [-5,-3,0,3,5]..."
RESPONSE=$(curl -s -X POST $URL/sum \
    -H "Content-Type: application/json" \
    -d '{"numbers":[-5,-3,0,3,5]}')

RESULT=$(echo $RESPONSE | grep -o '"result":[0-9.-]*' | cut -d: -f2)
if [ "$RESULT" = "0" ]; then
    echo "   ✓ Negative numbers passed: $RESULT"
else
    echo "   ✗ Negative numbers failed: expected 0, got $RESULT"
fi

echo ""

# Test 5: Decimals
echo "5. Decimal numbers [1.5, 2.5, 3.5]..."
RESPONSE=$(curl -s -X POST $URL/sum \
    -H "Content-Type: application/json" \
    -d '{"numbers":[1.5,2.5,3.5]}')

RESULT=$(echo $RESPONSE | grep -o '"result":[0-9.]*' | cut -d: -f2)
if [ "$RESULT" = "7.5" ]; then
    echo "   ✓ Decimal numbers passed: $RESULT"
else
    echo "   ✗ Decimal numbers failed: expected 7.5, got $RESULT"
fi

echo ""
echo "=== Tests complete ==="
