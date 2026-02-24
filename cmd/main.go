package main

import (
	"encoding/json"
	"log"
	"net/http"
	_ "net/http/pprof"

	"github.com/gorilla/mux"
)

// SumRequest represents the request body for sum operation
type SumRequest struct {
	Numbers []float64 `json:"numbers"`
}

// SumResponse represents the response body
type SumResponse struct {
	Result float64 `json:"result"`
}

// Version 1: Simple implementation with allocations
func sumHandler(w http.ResponseWriter, r *http.Request) {
	var req SumRequest

	decoder := json.NewDecoder(r.Body)
	if err := decoder.Decode(&req); err != nil {
		http.Error(w, "Invalid request body", http.StatusBadRequest)
		return
	}
	defer r.Body.Close()

	// Naive sum calculation
	var sum float64
	for _, num := range req.Numbers {
		sum += num
	}

	response := SumResponse{Result: sum}
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// Health check endpoint
func healthHandler(w http.ResponseWriter, r *http.Request) {
	w.WriteHeader(http.StatusOK)
	w.Write([]byte("OK"))
}

func main() {
	r := mux.NewRouter()

	// API endpoints
	r.HandleFunc("/sum", sumHandler).Methods("POST")
	r.HandleFunc("/health", healthHandler).Methods("GET")

	// pprof endpoints - register with mux
	r.PathPrefix("/debug/pprof/").Handler(http.DefaultServeMux)

	log.Println("Starting server on :8080")
	log.Println("pprof available at http://localhost:8080/debug/pprof/")

	if err := http.ListenAndServe(":8080", r); err != nil {
		log.Fatal(err)
	}
}
