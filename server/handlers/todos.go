package handlers

import (
	"encoding/json"
	"net/http"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/gorilla/websocket"
	"github.com/hilfon/todo/db"
	"github.com/hilfon/todo/middleware"
	"github.com/hilfon/todo/models"
	ws "github.com/hilfon/todo/ws"
)

var upgrader = websocket.Upgrader{
	CheckOrigin: func(r *http.Request) bool { return true }, // Tailscale network is trusted
}

// ListTodos returns all todos ordered by creation time.
func ListTodos(w http.ResponseWriter, r *http.Request) {
	rows, err := db.DB.Query(`
		SELECT id, text, done, created_by, done_by, created_at, updated_at
		FROM todos ORDER BY created_at ASC
	`)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	defer rows.Close()

	todos := []models.Todo{}
	for rows.Next() {
		var t models.Todo
		if err := rows.Scan(&t.ID, &t.Text, &t.Done, &t.CreatedBy, &t.DoneBy, &t.CreatedAt, &t.UpdatedAt); err != nil {
			http.Error(w, "internal error", http.StatusInternalServerError)
			return
		}
		todos = append(todos, t)
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(todos)
}

// CreateTodo adds a new item to the list.
func CreateTodo(w http.ResponseWriter, r *http.Request) {
	var body struct {
		Text string `json:"text"`
	}
	if err := json.NewDecoder(r.Body).Decode(&body); err != nil {
		http.Error(w, "invalid request body", http.StatusBadRequest)
		return
	}
	body.Text = strings.TrimSpace(body.Text)
	if body.Text == "" {
		http.Error(w, "text required", http.StatusBadRequest)
		return
	}

	username := middleware.UsernameFromCtx(r.Context())
	now := time.Now().UTC()
	id := uuid.New().String()

	_, err := db.DB.Exec(`
		INSERT INTO todos (id, text, done, created_by, created_at, updated_at)
		VALUES (?, ?, 0, ?, ?, ?)`,
		id, body.Text, username, now, now,
	)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	todo := models.Todo{
		ID:        id,
		Text:      body.Text,
		Done:      false,
		CreatedBy: username,
		CreatedAt: now,
		UpdatedAt: now,
	}

	ws.Global.Broadcast(username)

	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(http.StatusCreated)
	json.NewEncoder(w).Encode(todo)
}

// UpdateTodo patches text and/or done state for a single todo.
func UpdateTodo(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if id == "" {
		http.Error(w, "missing id", http.StatusBadRequest)
		return
	}

	var body struct {
		Text *string `json:"text"`
		Done *bool   `json:"done"`
	}
	if err := json.NewDecoder(r.Body).Decode(&body); err != nil {
		http.Error(w, "invalid request body", http.StatusBadRequest)
		return
	}

	username := middleware.UsernameFromCtx(r.Context())
	now := time.Now().UTC()

	if body.Text != nil {
		trimmed := strings.TrimSpace(*body.Text)
		if trimmed == "" {
			http.Error(w, "text cannot be empty", http.StatusBadRequest)
			return
		}
		_, err := db.DB.Exec(
			`UPDATE todos SET text = ?, updated_at = ? WHERE id = ?`,
			trimmed, now, id,
		)
		if err != nil {
			http.Error(w, "internal error", http.StatusInternalServerError)
			return
		}
	}

	if body.Done != nil {
		var doneBy interface{}
		if *body.Done {
			doneBy = username
		}
		_, err := db.DB.Exec(
			`UPDATE todos SET done = ?, done_by = ?, updated_at = ? WHERE id = ?`,
			*body.Done, doneBy, now, id,
		)
		if err != nil {
			http.Error(w, "internal error", http.StatusInternalServerError)
			return
		}
	}

	ws.Global.Broadcast(username)

	// Return the updated todo.
	var t models.Todo
	err := db.DB.QueryRow(`
		SELECT id, text, done, created_by, done_by, created_at, updated_at
		FROM todos WHERE id = ?`, id,
	).Scan(&t.ID, &t.Text, &t.Done, &t.CreatedBy, &t.DoneBy, &t.CreatedAt, &t.UpdatedAt)
	if err != nil {
		http.Error(w, "not found", http.StatusNotFound)
		return
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(t)
}

// DeleteTodo removes a todo by id.
func DeleteTodo(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	if id == "" {
		http.Error(w, "missing id", http.StatusBadRequest)
		return
	}

	username := middleware.UsernameFromCtx(r.Context())

	res, err := db.DB.Exec(`DELETE FROM todos WHERE id = ?`, id)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	n, _ := res.RowsAffected()
	if n == 0 {
		http.Error(w, "not found", http.StatusNotFound)
		return
	}

	ws.Global.Broadcast(username)
	w.WriteHeader(http.StatusNoContent)
}

// ServeWS upgrades the connection to WebSocket and keeps it alive.
// The client authenticates via ?token=<jwt> (handled by middleware before reaching here).
func ServeWS(w http.ResponseWriter, r *http.Request) {
	conn, err := upgrader.Upgrade(w, r, nil)
	if err != nil {
		return
	}
	ws.Global.Register(conn)

	// Block until the client disconnects; discard any incoming messages.
	for {
		if _, _, err := conn.ReadMessage(); err != nil {
			break
		}
	}
	ws.Global.Unregister(conn)
}
