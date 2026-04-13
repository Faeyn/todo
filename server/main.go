package main

import (
	"log"
	"net/http"
	"os"

	"github.com/hilfon/todo/db"
	"github.com/hilfon/todo/handlers"
	"github.com/hilfon/todo/middleware"
)

func main() {
	if err := db.Init(); err != nil {
		log.Fatalf("db init: %v", err)
	}

	mux := http.NewServeMux()

	// Auth (public)
	mux.HandleFunc("POST /auth/register", handlers.Register)
	mux.HandleFunc("POST /auth/login", handlers.Login)

	// Todos (protected)
	mux.Handle("GET /todos", middleware.Auth(http.HandlerFunc(handlers.ListTodos)))
	mux.Handle("POST /todos", middleware.Auth(http.HandlerFunc(handlers.CreateTodo)))
	mux.Handle("PATCH /todos/{id}", middleware.Auth(http.HandlerFunc(handlers.UpdateTodo)))
	mux.Handle("DELETE /todos/{id}", middleware.Auth(http.HandlerFunc(handlers.DeleteTodo)))

	// WebSocket (protected via ?token= query param)
	mux.Handle("GET /ws", middleware.Auth(http.HandlerFunc(handlers.ServeWS)))

	addr := os.Getenv("ADDR")
	if addr == "" {
		addr = ":8080"
	}

	log.Printf("todo server listening on %s", addr)
	if err := http.ListenAndServe(addr, mux); err != nil {
		log.Fatalf("server: %v", err)
	}
}
