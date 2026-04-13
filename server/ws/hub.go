package ws

import (
	"encoding/json"
	"log"
	"sync"

	"github.com/gorilla/websocket"
)

// Event is broadcast to every connected client when the todo list changes.
type Event struct {
	Event string `json:"event"`
	By    string `json:"by"`
}

// Hub maintains the set of active WebSocket clients and broadcasts messages.
type Hub struct {
	mu      sync.Mutex
	clients map[*websocket.Conn]struct{}
}

var Global = &Hub{
	clients: make(map[*websocket.Conn]struct{}),
}

func (h *Hub) Register(conn *websocket.Conn) {
	h.mu.Lock()
	h.clients[conn] = struct{}{}
	h.mu.Unlock()
}

func (h *Hub) Unregister(conn *websocket.Conn) {
	h.mu.Lock()
	delete(h.clients, conn)
	h.mu.Unlock()
	conn.Close()
}

// Broadcast sends an "updated" event to all connected clients.
func (h *Hub) Broadcast(by string) {
	msg, _ := json.Marshal(Event{Event: "updated", By: by})

	h.mu.Lock()
	defer h.mu.Unlock()

	for conn := range h.clients {
		if err := conn.WriteMessage(websocket.TextMessage, msg); err != nil {
			log.Printf("ws write error, dropping client: %v", err)
			delete(h.clients, conn)
			conn.Close()
		}
	}
}