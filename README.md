# Geo Link

Geo Link is a Rails information management application for countries, treaties, geopolitical events and diplomatic relationships. Visitors can browse and search public records, while approved administrators manage the information through protected pages.

**Live application:** [geo-link.onrender.com](https://geo-link.onrender.com/)

**Project status:** The application is implemented and deployed. The academic report and video demonstration are being completed separately.

## Features

### Public pages

- Browse countries, treaties, geopolitical events and diplomatic relationships without an account.
- Search country records and filter by active status.
- View a country's timeline of linked treaties and events, ordered from newest to oldest.
- Search treaties by name, status and signing-date range, and sort the results using Ransack.
- Search events and relationships and follow links to their details and associated countries.
- View an embedded OpenStreetMap on the homepage. The map is independent of the application records.
- Request administrator access using a name, email address, password and reason.

### Administrator pages

- Create, edit and delete countries, treaties, geopolitical events and diplomatic relationships.
- Select participating countries when maintaining treaties and events.
- Approve or reject administrator requests and view the administrator directory.
- Move between management sections using header shortcuts.

New applicants have an ordinary account until an existing administrator approves their request. Sign-in checks the saved role, and administrator sessions expire after eight hours. Passwords are stored as bcrypt digests.

## Technology stack

| Component | Technology |
| --- | --- |
| Language and framework | Ruby 3.4.13 and Rails 8.1 |
| Interface | HTML, ERB, Bootstrap 5.3.3 and custom CSS |
| JavaScript | Hotwire Turbo, Stimulus and import maps |
| Local and test databases | SQLite, with a separate database for tests |
| Production database | Neon PostgreSQL |
| Application hosting | Render, running Puma |
| Search | Ransack |
| Authentication | bcrypt and Rails `has_secure_password` |
| Tests | Minitest, Rails integration tests, Capybara and Selenium |
| Version control and CI | Git, GitHub and GitHub Actions |

## Application structure

The application follows Rails' Model–View–Controller structure. Models define validation and associations, controllers process requests, and ERB views display the results.

Countries and treaties are linked through `treaty_participants`. Countries and events are linked through `event_countries`. Diplomatic relationships reference two country records. Administrator requests reference an applicant and, once reviewed, an administrator.

The custom library in `lib/geo_link/country_timeline.rb` combines treaties and events into a common entry structure. It sorts entries by date, marks ongoing events and leaves undated treaties out of the timeline.

## Local development

Use Linux or WSL Ubuntu with Ruby 3.4.13, Bundler and the native libraries needed by the gems. These include SQLite support, PostgreSQL client development libraries and libvips. Browser tests also need compatible Chrome and ChromeDriver installations.

```bash
git clone https://github.com/danielbroderick98/geo-link.git
cd geo-link
bundle install
bin/rails db:prepare
bin/rails server
```

Open [http://localhost:3000](http://localhost:3000). A fresh database does not contain the deployed records or an administrator account. Do not expect the live data to appear after cloning the repository.

### Create the first local administrator

Run this task in an interactive terminal:

```bash
bin/rails admin:create
```

The task prompts for a name, email address and a password of at least 12 characters. Password entry is hidden. Sign in at `/admin/login` afterwards.

Once an administrator exists, other applicants can use `/user/admin_requests/new`. A signed-in administrator reviews requests through the **Admin requests** link. Decisions do not currently send email notifications.

## Tests and checks

Run the regular test suite:

```bash
bin/rails test
```

Run the browser tests:

```bash
bin/rails test:system
```

Browser tests run headlessly, so they do not open a visible browser window. CI uses Chrome 157.0.8103.78 with its matching ChromeDriver because Capybara 3.40 has a session-reset incompatibility with Chrome 158. For local browser tests, point `CHROME_BIN` and `SE_CHROMEDRIVER` to an installed compatible pair if needed.

Run the timeline library tests independently of Rails:

```bash
ruby -Itest test/lib/geo_link/country_timeline_test.rb
```

Run the code checks:

```bash
bin/rubocop
bin/brakeman --no-pager
bin/bundler-audit check --update
bin/importmap audit
```

Tests cover timeline behaviour, search filters, CRUD operations, validation, access control, administrator requests, record transfers, deletion confirmation and country-list scrolling. Tests use fixtures and the test database, rather than the live Neon database.

## CI and release workflow

The workflow in `.github/workflows/ci.yml` runs on pull requests and pushes to `main`. It contains five jobs:

| Job | Checks |
| --- | --- |
| `scan_ruby` | Brakeman and Bundler Audit |
| `scan_js` | Importmap dependency audit |
| `lint` | RuboCop |
| `test` | Regular automated tests |
| `system-test` | Browser system tests |

Development takes place on `test`. Changes are pushed and reviewed through a pull request into `main`. The release process is to resolve failed checks before merging, deploy the merged version through Render and check the changed features on the live site. This describes the working process; it does not imply that GitHub branch-protection rules enforce it.

Failed browser checks upload screenshots and Chrome logs as workflow artifacts.

## Deployment

Render runs the Rails application from `main`. Neon stores the production records in PostgreSQL. SQLite remains the local development and test database.

The Render build command is:

```bash
bundle install && SECRET_KEY_BASE_DUMMY=1 bin/rails assets:precompile
```

The start command is:

```bash
bin/rails db:prepare && bundle exec puma -C config/puma.rb
```

`SECRET_KEY_BASE_DUMMY` is used only while compiling assets; production still needs its real secret configuration. Database preparation applies outstanding migrations before the web server starts.

Configure production settings through Render's environment settings:

| Variable | Purpose |
| --- | --- |
| `RAILS_ENV` | Set to `production`. |
| `DATABASE_URL` | Neon PostgreSQL connection string, including the required SSL settings. |
| `SECRET_KEY_BASE` | Production signing secret for Rails. |
| `RAILS_MASTER_KEY` | Required if the deployment uses encrypted Rails credentials. |

Keep secret values out of Git, screenshots and documentation. No administrator passwords or database credentials are included in this README.

The free Render service can pause after inactivity, so the first visit may take longer while it starts. Production records belong in Neon rather than Render's temporary local filesystem.

## Record transfer

The record-transfer tasks copy the six country, treaty, event, relationship and join tables. They preserve IDs and associations and exclude user accounts and administrator requests.

Export records from the current local database:

```bash
bin/rails records:export
```

The default file is `tmp/geo_link_records.json`. Import an export into the database selected by the current Rails environment:

```bash
bin/rails 'records:import[tmp/geo_link_records.json]'
```

Prepare the destination database first and check the environment before importing. A repeat import skips matching records. Conflicting or invalid data rolls back the import. These tasks transfer application records; they are not a full database backup or recovery system.

## Current limitations and further work

- Administrator requests are reviewed in the application; email notifications and password recovery are not implemented.
- Directory lists have search and scrolling but do not yet use pagination.
- The browser interface uses Rails HTML routes; there is no separate JSON API.
- A full backup and recovery procedure remains further work.

## Academic context

Geo Link was developed for the Cloud Application Development module at the National College of Ireland. It demonstrates a Rails information management system, a custom Ruby library, third-party gem integration, automated testing, continuous integration and public cloud deployment.
