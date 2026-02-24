#!/bin/bash

# Script to automate profiling and comparison
# Usage: ./profile_and_compare.sh [baseline|optimized]

VERSION=${1:-baseline}
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_DIR="profiling_results"

mkdir -p $RESULTS_DIR

echo "=== Profiling $VERSION version ==="
echo "Timestamp: $TIMESTAMP"
echo ""

# Start server in background
echo "Starting server..."
go run cmd/main.go > $RESULTS_DIR/server_${VERSION}_${TIMESTAMP}.log 2>&1 &
SERVER_PID=$!
sleep 3

# Check if server started
if ! kill -0 $SERVER_PID 2>/dev/null; then
    echo "Error: Server failed to start"
    cat $RESULTS_DIR/server_${VERSION}_${TIMESTAMP}.log
    exit 1
fi

# Check if server is responding
if ! curl -s http://localhost:8080/health > /dev/null; then
    echo "Error: Server not responding"
    cat $RESULTS_DIR/server_${VERSION}_${TIMESTAMP}.log
    kill $SERVER_PID 2>/dev/null
    exit 1
fi

echo "Server is running and responding"

echo "Server started with PID: $SERVER_PID"

# Run benchmarks
echo ""
echo "Running benchmarks..."
go test -bench=. -benchmem -benchtime=3s > $RESULTS_DIR/bench_${VERSION}_${TIMESTAMP}.txt
echo "Benchmarks saved to: $RESULTS_DIR/bench_${VERSION}_${TIMESTAMP}.txt"

# Run load test
echo ""
echo "Running load test..."
bash load_test.sh > $RESULTS_DIR/loadtest_${VERSION}_${TIMESTAMP}.txt 2>&1
echo "Load test results saved to: $RESULTS_DIR/loadtest_${VERSION}_${TIMESTAMP}.txt"

# Collect CPU profile
echo ""
echo "Collecting CPU profile (30 seconds)..."
curl -s http://localhost:8080/debug/pprof/profile?seconds=30 > $RESULTS_DIR/cpu_${VERSION}_${TIMESTAMP}.prof
echo "CPU profile saved to: $RESULTS_DIR/cpu_${VERSION}_${TIMESTAMP}.prof"

# Generate some load for memory profiling
echo ""
echo "Generating load for memory profiling..."
bash load_test.sh > /dev/null 2>&1

# Collect memory profile
echo "Collecting memory profile..."
curl -s http://localhost:8080/debug/pprof/heap > $RESULTS_DIR/mem_${VERSION}_${TIMESTAMP}.prof
echo "Memory profile saved to: $RESULTS_DIR/mem_${VERSION}_${TIMESTAMP}.prof"

# Collect allocs profile
echo "Collecting allocations profile..."
curl -s http://localhost:8080/debug/pprof/allocs > $RESULTS_DIR/allocs_${VERSION}_${TIMESTAMP}.prof
echo "Allocations profile saved to: $RESULTS_DIR/allocs_${VERSION}_${TIMESTAMP}.prof"

# Collect trace
echo ""
echo "Collecting trace (10 seconds)..."
curl -s http://localhost:8080/debug/pprof/trace?seconds=10 > $RESULTS_DIR/trace_${VERSION}_${TIMESTAMP}.out
echo "Trace saved to: $RESULTS_DIR/trace_${VERSION}_${TIMESTAMP}.out"

# Stop server
echo ""
echo "Stopping server..."
kill $SERVER_PID
wait $SERVER_PID 2>/dev/null

echo ""
echo "=== Profiling complete ==="
echo ""
echo "Results saved in: $RESULTS_DIR/"
echo ""
echo "To analyze profiles:"
echo "  CPU:    go tool pprof -http=:8081 $RESULTS_DIR/cpu_${VERSION}_${TIMESTAMP}.prof"
echo "  Memory: go tool pprof -http=:8082 $RESULTS_DIR/mem_${VERSION}_${TIMESTAMP}.prof"
echo "  Allocs: go tool pprof -http=:8083 $RESULTS_DIR/allocs_${VERSION}_${TIMESTAMP}.prof"
echo "  Trace:  go tool trace $RESULTS_DIR/trace_${VERSION}_${TIMESTAMP}.out"
echo ""

# If we have both baseline and optimized, compare them
if [ -f "$RESULTS_DIR/bench_baseline_"*.txt ] && [ -f "$RESULTS_DIR/bench_optimized_"*.txt ]; then
    echo "Comparing baseline vs optimized..."
    BASELINE_BENCH=$(ls -t $RESULTS_DIR/bench_baseline_*.txt | head -1)
    OPTIMIZED_BENCH=$(ls -t $RESULTS_DIR/bench_optimized_*.txt | head -1)
    
    if command -v benchstat &> /dev/null; then
        echo ""
        benchstat $BASELINE_BENCH $OPTIMIZED_BENCH | tee $RESULTS_DIR/comparison_${TIMESTAMP}.txt
    else
        echo "Install benchstat for comparison: go install golang.org/x/perf/cmd/benchstat@latest"
    fi
fi
