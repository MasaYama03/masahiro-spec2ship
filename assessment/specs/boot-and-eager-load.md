# The application must boot with eager loading and in production

## Spec

Two defects stop the app from starting where it matters. The WebSocket middleware classes are spelled `WebSocket` while their file names say `websocket`, so the autoloader cannot resolve them when eager loading is on (CI, and production by default). Separately, the production environment file configures Active Job, but the Active Job railtie is never required, so the production environment fails to load at all.

## Acceptance criteria

- Given the application with eager loading enabled
- When every constant is loaded
- Then no naming error is raised
- Given the production environment and a secret key
- When the application is started
- Then the process exits successfully

## Design plan

Make class and file names agree (or declare the acronym once), and require the Active Job railtie where the other railties are required. Boot specs in `api/spec/boot/eager_load_spec.rb` cover both. No behaviour change beyond starting up.
