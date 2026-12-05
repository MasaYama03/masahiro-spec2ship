# A second connection on the same invite token replaces the first

## Spec

Nothing stops two sockets from running the same interview. Each takes its turn counter from the database when it connects, so the two collide on the unique turn number and the second turn is dropped by the duplicate rule. Two model sessions also run (AUD-19). A candidate who refreshes the page or opens a second tab hits this.

The newest connection for a session now replaces the older one. The older browser socket gets an error message with the code `replaced` and is closed, its model client is closed without handing over text that belongs to the abandoned connection, and its disconnect does not start the grace timer that ends the session. The registry is held in the process, so this covers connections that reach the same server process; running several processes would need a shared registry, which is a stated limit.

## Acceptance criteria

- Given a connection already open for a session
- When a second connection opens for the same session
- Then the first browser socket receives `replaced` and is closed
- Given a connection that was replaced
- When its socket closes
- Then no end of the session is scheduled
- Given a connection that was replaced
- When the second connection is running
- Then the first model client is closed
- Given a socket that closed and a new connection for the same session
- When the grace period of the closed socket expires
- Then the session is not ended
- Given a socket that closed and nobody reconnected
- When the grace period expires
- Then the session is ended as before
- Given a single connection that closes
- When no other connection replaced it
- Then the grace timer is scheduled as before

## Design plan

`AudioWebSocketMiddleware` keeps a registry of the live connection per session id, guarded by a mutex. After authentication, `register_connection` marks any earlier state as replaced, tells and closes its socket, closes its model client with `supersede!(flush: false)`, and stores the new one. `handle_browser_close` skips the grace timer for a replaced state and removes its own entry only if it is still the registered one. Specs drive `handle_browser_open` with the authentication and the model connection stubbed.
