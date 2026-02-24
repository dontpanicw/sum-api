package main

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
)

type SumRequest struct {
	Numbers []float64 `json:"numbers"`
}

type SumResponse struct {
	Result float64 `json:"result"`
}

// Benchmark for small arrays
func BenchmarkSumSmall(b *testing.B) {
	req := SumRequest{Numbers: []float64{1, 2, 3, 4, 5}}
	benchmarkSum(b, req)
}

// Benchmark for medium arrays
func BenchmarkSumMedium(b *testing.B) {
	numbers := make([]float64, 100)
	for i := range numbers {
		numbers[i] = float64(i)
	}
	req := SumRequest{Numbers: numbers}
	benchmarkSum(b, req)
}

// Benchmark for large arrays
func BenchmarkSumLarge(b *testing.B) {
	numbers := make([]float64, 10000)
	for i := range numbers {
		numbers[i] = float64(i)
	}
	req := SumRequest{Numbers: numbers}
	benchmarkSum(b, req)
}

func benchmarkSum(b *testing.B, req SumRequest) {
	body, _ := json.Marshal(req)
	
	b.ResetTimer()
	b.ReportAllocs()
	
	for i := 0; i < b.N; i++ {
		r := httptest.NewRequest("POST", "/sum", bytes.NewReader(body))
		w := httptest.NewRecorder()
		
		sumHandler(w, r)
		
		if w.Code != http.StatusOK {
			b.Fatalf("Expected status 200, got %d", w.Code)
		}
	}
}

// Helper function for testing
func sumHandler(w http.ResponseWriter, r *http.Request) {
	var req SumRequest
	
	decoder := json.NewDecoder(r.Body)
	if err := decoder.Decode(&req); err != nil {
		http.Error(w, "Invalid request body", http.StatusBadRequest)
		return
	}
	defer r.Body.Close()

	var sum float64
	for _, num := range req.Numbers {
		sum += num
	}

	response := SumResponse{Result: sum}
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}
