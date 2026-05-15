# Taxpayer Behavioral Analytics Landing Platform (Production Design)

## 1) System Architecture

### 1.1 Logical Components
- **LandingPortal (ASP.NET Core MVC)**: Resolves encrypted token, renders campaign page, injects tracking context and SDK.
- **TrackingAPI (ASP.NET Core Web API)**: High-throughput ingestion for sessions/events, anti-abuse checks, bot filtering, validation.
- **DashboardPortal (ASP.NET Core MVC + SignalR)**: Internal reporting portal with real-time KPIs and exports.
- **SharedLibrary**: Domain entities, DTOs, enums, repository/service contracts, security helpers.
- **SQL Server**: Operational analytics store with partitioned `EventLog` and campaign/session dimensions.

### 1.2 Request/Event Flow
1. SMS contains `https://domain.com/campaign?t=<encrypted_token>`.
2. LandingPortal decrypts token, validates expiry/signature, resolves taxpayer-campaign mapping.
3. LandingPortal starts a session via TrackingAPI (`POST /api/v1/sessions`).
4. `tracking.js` sends batched behavior events (`POST /api/v1/events/batch`) + heartbeat every 10s.
5. TrackingAPI persists event stream to SQL Server and pushes aggregate deltas via SignalR.
6. DashboardPortal consumes real-time hub and queries reporting APIs.
7. Export APIs generate Excel (ClosedXML) / PDF (QuestPDF).

### 1.3 Deployment Topology
- Reverse proxy/WAF -> App Gateway -> App Services/Kubernetes pods:
  - landingportal
  - trackingapi (horizontally scaled, stateless)
  - dashboardportal
- SQL Server Always On availability groups.
- Redis for short-lived dedupe + rate-limit counters.
- Queue/background worker for heavy aggregations.

---

## 2) SQL Server Schema

See `sql/001_initial_schema.sql`.

### Core Tables
- `CampaignMaster`
- `TaxpayerRecipient`
- `UserSession`
- `EventLog` (event-driven, partitioned)

### Scale Features
- Clustered index on `(EventDateKey, EventId)` for partition alignment.
- Nonclustered indexes for `SessionId`, `EventType`, `EventTime`, and campaign/date KPI queries.
- Partition function/scheme by month (`EventDateKey`) for large-volume event retention/archival.

---

## 3) Backend Architecture

### 3.1 Project Responsibilities
- **TrackingAPI**
  - Session lifecycle APIs
  - Event ingestion (single + batch)
  - Bot filtering, input validation, dedupe
  - Analytics/report APIs
- **LandingPortal**
  - Tokenized campaign entrypoint
  - Localized campaign rendering (EN/UR-ready)
  - CTA redirect endpoints (tracked)
- **DashboardPortal**
  - KPI dashboards
  - Filters by campaign/date/channel
  - Real-time active user counters via SignalR

### 3.2 Service Layer Pattern
- `ITokenService` / `TokenService`
- `ISessionService` / `SessionService`
- `IEventIngestionService` / `EventIngestionService`
- `IBotDetectionService` / `BotDetectionService`
- `IAnalyticsQueryService` / `AnalyticsQueryService`
- `IExportService` / `ExportService`

### 3.3 Repository Pattern
- Generic `IRepository<T>` + specific repositories:
  - `ICampaignRepository`
  - `ITaxpayerRecipientRepository`
  - `IUserSessionRepository`
  - `IEventLogRepository`

---

## 4) Frontend Architecture

### Landing Page
- Bootstrap 5 responsive layout.
- Campaign-specific hero/content/video/CTA.
- Bilingual placeholders with resource files.
- Minimal sensitive data on client; no NTN exposure.

### Tracking Integration
- `tracking.js` initialized with:
  - `sessionId`
  - API base URL
  - token hash fingerprint (non-PII)
  - campaign slug

---

## 5) Tracking SDK Design (`tracking.js`)

### Functional Requirements Implemented
- Central function `trackEvent(eventType, data)`.
- Auto-capture:
  - page open/close
  - visibility changes
  - scroll milestones/max depth/time-to-scroll
  - video play/pause/complete/watch duration
  - CTA clicks
  - heartbeat every 10s
- Batching + retry + dedupe keys.
- `navigator.sendBeacon()` on unload.
- Session-local sequence numbers to prevent duplicates.

---

## 6) Security Design

- HTTPS enforced + HSTS.
- Encrypted signed token (AES-GCM payload + HMAC/rotating keys via KeyVault).
- Strict token TTL and one-campaign binding.
- Rate limiting by IP + token fingerprint.
- Bot/headless heuristics + deny/flag strategy.
- Server-side validation for every event DTO.
- Secure headers (CSP, X-Content-Type-Options, Referrer-Policy, Frame-Ancestors).
- Anti-forgery not required for ingestion APIs using signed bearer/session keys, but enabled for MVC forms.
- No plaintext NTN in URL, logs, or frontend payloads.

---

## 7) Dashboard Design

Primary KPI widgets:
- Total SMS sent
- Total visits
- CTR
- Avg session duration
- Avg scroll depth
- Video completion rate
- Register clicks
- File clicks
- Bounce rate
- Return visits
- Real-time active users

Visuals:
- Funnel: Sent -> Opened -> Engaged -> CTA click
- Heatmap by hour/day
- Campaign comparison table
- Geo distribution

---

## 8) API Documentation (v1)

### Session APIs
- `POST /api/v1/sessions`
  - Creates/returns active session for token visitor
- `POST /api/v1/sessions/{sessionId}/close`
  - Finalizes duration and close reason

### Event APIs
- `POST /api/v1/events`
- `POST /api/v1/events/batch`

### Dashboard/Reporting APIs
- `GET /api/v1/analytics/summary?campaignId=&from=&to=`
- `GET /api/v1/analytics/timeseries?...`
- `GET /api/v1/analytics/events?...`

### Export APIs
- `GET /api/v1/exports/campaign.xlsx?...`
- `GET /api/v1/exports/campaign.pdf?...`

---

## 9) Step-by-Step Implementation Plan

1. Bootstrap solution/projects and shared contracts.
2. Build SQL schema + EF Core models/migrations.
3. Implement token encryption/decryption service.
4. Implement session creation/closure APIs.
5. Implement event ingestion APIs with validation + dedupe.
6. Build tracking SDK and wire into landing page.
7. Add bot detection and rate limiting middleware.
8. Build dashboard queries and SignalR hub updates.
9. Add Excel/PDF export services.
10. Add observability (structured logs, tracing, metrics).
11. Load/perf testing for ingestion throughput.
12. Security hardening + pen test + production rollout.

---

## 10) Production Deployment Strategy

- CI/CD stages:
  1. Build + unit tests
  2. Integration tests (API + DB)
  3. SAST/dependency scan
  4. Containerize + sign image
  5. Deploy staging -> smoke/perf tests
  6. Blue/green production cutover
- Secrets in managed vault.
- DB migration gating with prechecks.
- Auto-scale TrackingAPI by CPU/RPS/queue depth.
- Retention strategy: hot 6 months, warm archive beyond.
- DR: cross-region replica + tested restore runbooks.

## 11) Four Landing Pages (Implemented Location)

The four landing pages are implemented in `src/LandingPortal/Views/Campaign/`:

1. `TaxAwareness.cshtml` -> `/campaign/tax-awareness`
2. `FilerBenefits.cshtml` -> `/campaign/filer-benefits`
3. `DeadlineReminder.cshtml` -> `/campaign/deadline-reminder`
4. `WithholdingCalculator.cshtml` -> `/campaign/withholding-calculator`

Routing is in `src/LandingPortal/Controllers/CampaignController.cs`, and all pages share `src/LandingPortal/Views/Campaign/_LandingLayout.cshtml`.
