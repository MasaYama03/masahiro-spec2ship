# A web request without a tenant must see no tenant data

## Spec

The tenant scope on the models only applies when a tenant key has been set for the request. The tenant resolver sets it only when an organisation is found, so a request whose organisation cannot be resolved runs with no scope at all and any scoped query inside it would return every organisation's rows. The scope must fail closed for web requests.

## Acceptance criteria

- Given a web request whose organisation cannot be resolved
- When the application code runs
- Then a tenant context is still present and it matches no organisation, so scoped queries return nothing
- Given a web request whose organisation is resolved
- Then the tenant context is that organisation
- Given the public candidate call that ends a session by invite token
- When no organisation was resolved from the request
- Then it still works, because it sets the tenant from the session it found

## Design plan

The tenant resolver always sets the tenant context for a request, with no value when nothing was resolved. Background jobs and the audio sockets run outside web requests and are trusted by design: they keep working unscoped and are listed as a known limit in the audit. The candidate end-of-session call runs inside the session's own tenant. Specs in `api/spec/middlewares/tenant_resolver_middleware_spec.rb` and `api/spec/requests/candidate_end_session_spec.rb`.
