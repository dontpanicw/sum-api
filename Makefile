.PHONY: run build test bench profile-cpu profile-mem profile-trace load-test clean

# Run the server
run:
	go run cmd/main.go

# Build the binary
build:
	go build -o bin/sum-api cmd/main.go

# Run tests
test:
	go test -v ./...

# Run benchmarks
bench:
	go test -bench=. -benchmem -benchtime=3s | tee bench_results.txt

# Run benchmarks and save to file for comparison
bench-save:
	go test -bench=. -benchmem -benchtime=3s > bench_$(shell date +%Y%m%d_%H%M%S).txt

# CPU profiling
profile-cpu:
	@echo "Starting server with CPU profiling..."
	@echo "Run load test in another terminal, then press Ctrl+C"
	@go run cmd/main.go &
	@sleep 2
	@curl http://localhost:8080/debug/pprof/profile?seconds=30 > cpu.prof
	@pkill -f "go run cmd/main.go"
	@go tool pprof -http=:8081 cpu.prof

# Memory profiling
profile-mem:
	@echo "Starting server..."
	@go run cmd/main.go &
	@sleep 2
	@echo "Generating load..."
	@bash load_test.sh
	@echo "Capturing memory profile..."
	@curl http://localhost:8080/debug/pprof/heap > mem.prof
	@pkill -f "go run cmd/main.go"
	@go tool pprof -http=:8081 mem.prof

# Trace profiling
profile-trace:
	@echo "Starting server..."
	@go run cmd/main.go &
	@sleep 2
	@curl http://localhost:8080/debug/pprof/trace?seconds=10 > trace.out
	@pkill -f "go run cmd/main.go"
	@go tool trace trace.out

# Load testing
load-test:
	@chmod +x load_test.sh
	@bash load_test.sh

# Clean generated files
clean:
	rm -f cpu.prof mem.prof trace.out *.txt bin/sum-api
	rm -rf bin/
