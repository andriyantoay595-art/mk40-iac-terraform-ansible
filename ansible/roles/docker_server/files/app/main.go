package main

import (
	"encoding/json"
	"errors"
	"io/fs"
	"log"
	"net/http"
	"os"
	"time"
)

type Incident struct {
	ID       string `json:"id"`
	Location string `json:"location"`
	Issue    string `json:"issue"`
	Status   string `json:"status"`
}

var seed = []Incident{
	{"INC-001", "Gedung A Lt. 2", "Wi-Fi tidak dapat terhubung", "open"},
	{"INC-002", "Lab Jaringan", "Switch port 12 mati", "in_progress"},
	{"INC-003", "Perpustakaan", "Proyektor tidak menyala", "resolved"},
}

// loadIncidents membaca tiket dari volume; jika belum ada, diisi data awal.
func loadIncidents(path string) ([]Incident, error) {
	raw, err := os.ReadFile(path)
	if errors.Is(err, fs.ErrNotExist) {
		raw, err = json.MarshalIndent(seed, "", "  ")
		if err != nil {
			return nil, err
		}
		return seed, os.WriteFile(path, raw, 0o640)
	}
	if err != nil {
		return nil, err
	}
	var items []Incident
	return items, json.Unmarshal(raw, &items)
}

func writeJSON(w http.ResponseWriter, code int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(code)
	if err := json.NewEncoder(w).Encode(v); err != nil {
		log.Println(err)
	}
}

func main() {
	dataFile := os.Getenv("DATA_FILE")
	if dataFile == "" {
		dataFile = "/data/incidents.json"
	}
	student := map[string]string{"name": os.Getenv("STUDENT_NAME"), "nim": os.Getenv("STUDENT_ID")}

	mux := http.NewServeMux()
	mux.HandleFunc("GET /{$}", func(w http.ResponseWriter, r *http.Request) {
		writeJSON(w, 200, map[string]any{"service": "campus-helpdesk-api", "student": student})
	})
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, r *http.Request) {
		writeJSON(w, 200, map[string]string{"status": "ok"})
	})
	mux.HandleFunc("GET /api/incidents", func(w http.ResponseWriter, r *http.Request) {
		items, err := loadIncidents(dataFile)
		if err != nil {
			log.Println(err)
			writeJSON(w, 500, map[string]string{"error": "gagal membaca data"})
			return
		}
		writeJSON(w, 200, map[string]any{"student": student, "incidents": items})
	})

	srv := &http.Server{Addr: ":8080", Handler: mux, ReadHeaderTimeout: 5 * time.Second}
	log.Println("listening on :8080")
	log.Fatal(srv.ListenAndServe())
}
