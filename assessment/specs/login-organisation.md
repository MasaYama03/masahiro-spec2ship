# Login must take the organisation from the user, not from the client

## Spec

Login chooses the organisation for the token from a header the client sends, falling back to the first organisation and then to a hard-coded name. A user has no organisation of their own. Any admin can therefore ask for a token for any organisation and then act as it. The organisation must come from the user's own record.

## Acceptance criteria

- Given an admin who belongs to organisation A
- When they log in while sending the scheme of organisation B
- Then the token is for organisation A, never B
- Given an admin who belongs to organisation A
- When they log in with their own scheme or none
- Then the token is for organisation A
- Given a user who belongs to no organisation
- When they log in with the right password
- Then login is refused and no token is issued

## Design plan

Add `tenant_id` to users, read the organisation scheme from that record when issuing the token, and ignore the client's header for the choice. A user without an organisation is refused (fails closed). Existing users are assigned the first organisation by the migration. Request spec in `api/spec/requests/login_organisation_spec.rb`. Sign-up and user management are out of scope: the platform has no user creation endpoint.
