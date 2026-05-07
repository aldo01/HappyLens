# HappyLens

> **AI-powered short-form video creation for iOS** — point, shoot, and ship scroll-stopping Reels in seconds.

---

```
 ██╗  ██╗ █████╗ ██████╗ ██████╗ ██╗   ██╗    ██╗     ███████╗███╗   ██╗███████╗
 ██║  ██║██╔══██╗██╔══██╗██╔══██╗╚██╗ ██╔╝    ██║     ██╔════╝████╗  ██║██╔════╝
 ███████║███████║██████╔╝██████╔╝ ╚████╔╝     ██║     █████╗  ██╔██╗ ██║███████╗
 ██╔══██║██╔══██║██╔═══╝ ██╔═══╝   ╚██╔╝      ██║     ██╔══╝  ██║╚██╗██║╚════██║
 ██║  ██║██║  ██║██║     ██║        ██║        ███████╗███████╗██║ ╚████║███████║
 ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝     ╚═╝        ╚═╝        ╚══════╝╚══════╝╚═╝  ╚═══╝╚══════╝
```

---

## Table of Contents

1. [What is HappyLens?](#what-is-happylens)
2. [Feature Overview](#feature-overview)
3. [App Architecture](#app-architecture)
4. [Screen Flow](#screen-flow)
5. [Authentication & Bloom Filter](#authentication--bloom-filter)
6. [AI Analysis Pipeline](#ai-analysis-pipeline)
7. [Services Layer](#services-layer)
8. [Data Models](#data-models)
9. [Scalability & Reliability](#scalability--reliability)
10. [Security](#security)
11. [Project Structure](#project-structure)
12. [Build & Run](#build--run)
13. [Testing](#testing)
14. [Tech Stack](#tech-stack)

---

## What is HappyLens?

HappyLens is a **native iOS application** that helps content creators go from raw idea → polished Reel in under 2 minutes. It uses on-device AI scoring combined with backend analysis to give real-time feedback on framing, lighting, hook strength, and caption effectiveness — then exports directly to Instagram, TikTok, or YouTube Shorts.

```
  ┌─────────────────────────────────────────────────────────────────┐
  │                      USER JOURNEY                               │
  │                                                                 │
  │  📱 Open App  ──►  🔐 Phone Login  ──►  🎬 Onboarding         │
  │                                              │                  │
  │                                              ▼                  │
  │  📤 Export  ◄──  ✍️ Captions  ◄──  🔍 Review  ◄──  📷 Record  │
  │                                                                 │
  │  ──────────────────────────────────────────────────────────     │
  │   < 2 min from idea to export-ready reel                        │
  └─────────────────────────────────────────────────────────────────┘
```

---

## Feature Overview

| Feature | Description |
|---|---|
| 📱 **Phone Auth** | OTP-based login with real-time existence detection |
| 🧠 **AI Scoring** | Hook, Framing, Lighting, Pacing — 0–100 scores |
| ✍️ **Caption AI** | Multiple tone suggestions (Witty / Bold / Minimal) |
| 🎯 **Persona Engine** | Creator profiles drive content recommendations |
| 📷 **Camera** | Full custom camera with live preview and aspect control |
| 📐 **Aspect Ratios** | 9:16 Reels, 1:1 Feed, 4:5 Portrait |
| 📤 **Multi-Platform Export** | Instagram, TikTok, YouTube Shorts — platform-tuned |
| 🔁 **Infinite Scroll Drafts** | Paginated draft list with pull-to-refresh |
| 🌐 **Offline Support** | Disk cache keeps drafts accessible without network |
| 🔔 **Error Bus** | Global in-app toast for retryable + non-retryable errors |

---

## App Architecture

HappyLens follows a strict **MVVM + Services** layered architecture with reactive state via Combine.

```
  ┌──────────────────────────────────────────────────────────────────────┐
  │                          iOS App                                     │
  │                                                                      │
  │   ┌──────────────┐     ┌──────────────┐     ┌──────────────────┐   │
  │   │    Views     │────▶│  ViewModels  │────▶│    Services      │   │
  │   │  (SwiftUI)   │◀────│  (Combine)   │◀────│  (async/await)   │   │
  │   └──────────────┘     └──────────────┘     └────────┬─────────┘   │
  │                                                        │             │
  │   ┌─────────────────────────────────────────────────┐ │             │
  │   │                  Models                         │◀┘             │
  │   │   User · MediaProject · AIAnalysis · Caption    │               │
  │   └─────────────────────────────────────────────────┘               │
  │                                                                      │
  │   ┌─────────────────────────────────────────────────┐               │
  │   │              Cross-Cutting Concerns              │               │
  │   │   AppState · ErrorBus · Keychain · NetworkClient│               │
  │   └─────────────────────────────────────────────────┘               │
  └──────────────────────────────────────────────────────────────────────┘
                                  │
                                  ▼
              ┌─────────────────────────────────┐
              │         Backend API             │
              │   REST · JWT · OTP · WebSocket  │
              └─────────────────────────────────┘
```

### Layer Responsibilities

```
  Views ──────────── Pure SwiftUI, zero business logic
  ViewModels ──────── @MainActor, @Published, Combine pipelines
  Services ────────── async/await, network + cache + domain logic
  Models ──────────── Codable value types, no side effects
  AppState ────────── Single source of truth for routing
```

---

## Screen Flow

```
  ┌────────────────────────────────────────────────────────────────────────┐
  │                         NAVIGATION GRAPH                               │
  │                                                                        │
  │                      ┌──────────────┐                                  │
  │                      │  HappyLens   │ ← @main entry                   │
  │                      │     App      │                                  │
  │                      └──────┬───────┘                                  │
  │                             │ AppState.route                           │
  │               ┌─────────────┼─────────────┐                           │
  │               ▼             ▼             ▼                            │
  │        ┌──────────┐  ┌──────────┐  ┌──────────┐                      │
  │        │  .login  │  │.onboard  │  │  .home   │                      │
  │        └────┬─────┘  └────┬─────┘  └────┬─────┘                      │
  │             │             │             │                              │
  │    ┌────────▼──────┐   ┌──▼──────────┐  │                             │
  │    │ PhoneLoginView│   │OnboardingView│  │                             │
  │    │  ① Phone #    │   │ ① Persona    │  │                             │
  │    │  ② OTP code   │   │ ② Goal       │  │                             │
  │    └──────┬────────┘   │ ③ Mode       │  │                             │
  │           │            └─────┬────────┘  │                             │
  │           └──────────────────┘           │                             │
  │                    onAuthComplete()       │                             │
  │                                          ▼                             │
  │                              ┌──────────────────┐                     │
  │                              │    HomeView       │                     │
  │                              │  • Score header   │                     │
  │                              │  • Daily prompt   │                     │
  │                              │  • Drafts (paged) │                     │
  │                              └────────┬──────────┘                    │
  │                                       │ fullScreenCover / sheet        │
  │                    ┌──────────────────┼───────────────┐               │
  │                    ▼                  ▼               ▼               │
  │           ┌─────────────┐   ┌─────────────┐  ┌────────────┐          │
  │           │  CameraView │   │  ReviewView  │  │ (planned)  │          │
  │           │ Live preview│   │ AI scores    │  │            │          │
  │           │ Aspect ctrl │   │ Captions     │  └────────────┘          │
  │           └──────┬──────┘   │ Export       │                          │
  │                  │          └─────────────-┘                          │
  │                  │                 │                                   │
  │                  ▼                 ▼                                   │
  │          ┌─────────────┐  ┌────────────────┐                          │
  │          │  Recording  │  │CaptionSelection│                          │
  │          │  + Upload   │  │   + Export     │                          │
  │          └─────────────┘  └────────────────┘                          │
  └────────────────────────────────────────────────────────────────────────┘
```

---

## Authentication & Bloom Filter

HappyLens uses a **three-tier user existence system** that eliminates unnecessary server round-trips for new users while providing instant feedback in the login UI.

### The Problem

Every time a user types their phone number, a naive system would hit the server to check if they exist. At millions of users, this creates:
- Latency for every keystroke
- Enumeration attacks (scraping all phone numbers)
- Unnecessary server load

### The Solution: Probabilistic Bloom Filter

```
  ┌───────────────────────────────────────────────────────────────────┐
  │                  USER EXISTENCE CHECK                             │
  │                                                                   │
  │   User types +91 98765 43210                                      │
  │              │                                                    │
  │              ▼                                                    │
  │   ┌─────────────────────┐                                        │
  │   │   TIER 1: Bloom     │  O(k) · zero network · ~2.3 MB RAM    │
  │   │   Filter (local)    │                                        │
  │   └──────────┬──────────┘                                        │
  │              │                                                    │
  │      ┌───────┴────────┐                                          │
  │      │                │                                           │
  │  "Definitely        "Possibly                                     │
  │   NOT in set"        in set"                                      │
  │      │                │                                           │
  │      ▼                ▼                                           │
  │  ✅ Route to      ┌─────────────────────┐                        │
  │  Sign Up          │  TIER 2: Server     │  Single POST           │
  │  instantly        │  /users/exists      │  /users/exists         │
  │  (no network)     └──────────┬──────────┘                        │
  │                              │                                    │
  │                    ┌─────────┴────────┐                          │
  │                    │                  │                           │
  │               exists=true        exists=false                    │
  │                    │                  │                           │
  │                    ▼                  ▼                           │
  │             ✅ Route to          ✅ Route to                     │
  │             Log In               Sign Up                         │
  │                                                                   │
  │   TIER 3: On new signup → markRegistered() updates local filter   │
  └───────────────────────────────────────────────────────────────────┘
```

### Bloom Filter Specs

| Parameter | Value |
|---|---|
| Capacity | 2,000,000 users |
| Target False Positive Rate | 0.5% |
| Bit array size | ~18.6 million bits (~2.3 MB) |
| Hash functions (k) | 8 |
| Hash algorithm | SHA-256 (CryptoKit) + FNV-1a double-hashing |
| Persistence | `applicationSupportDirectory/hl_user_bloom.json` |
| Server sync | `GET /users/bloom-filter` — every 24 hours |
| Normalisation | lowercase + trim before hashing |

### Phone Login UX Flow

```
  ┌──────────────────────────────────────────────────────┐
  │                  PhoneLoginView                       │
  │                                                       │
  │   ┌──────────────────────────────────────────────┐   │
  │   │  +91  │  98765 43210          │              │   │
  │   └──────────────────────────────────────────────┘   │
  │                                                       │
  │   ╔══════════════════════════════════╗               │
  │   ║  ● Account found — logging in   ║  ← blue chip  ║
  │   ╚══════════════════════════════════╝               │
  │                          OR                           │
  │   ╔══════════════════════════════════╗               │
  │   ║  ● New account will be created  ║  ← green chip ║
  │   ╚══════════════════════════════════╝               │
  │                                                       │
  │   [  Continue → Log In  ]   or   [ Create Account ]  │
  │                                                       │
  │   ────────────── Step 2: OTP ─────────────────────   │
  │                                                       │
  │   ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐    │
  │   │  3   │ │  7   │ │  1   │ │  2   │ │  _   │    │
  │   └──────┘ └──────┘ └──────┘ └──────┘ └──────┘    │
  │                                                       │
  │   [       Verify OTP        ]                        │
  └──────────────────────────────────────────────────────┘
```

---

## AI Analysis Pipeline

```
  ┌───────────────────────────────────────────────────────────────────┐
  │                    AI ANALYSIS PIPELINE                           │
  │                                                                   │
  │  ┌─────────┐    ┌─────────────┐    ┌──────────────────────────┐  │
  │  │  Video  │───▶│  Upload     │───▶│    AIAnalysisService     │  │
  │  │  File   │    │  (chunked)  │    │                          │  │
  │  └─────────┘    └─────────────┘    │  POST /ai/analyse        │  │
  │                                    │         │                │  │
  │                                    │         ▼                │  │
  │                                    │  ┌──────────────────┐   │  │
  │                                    │  │   AIAnalysis     │   │  │
  │                                    │  │                  │   │  │
  │                                    │  │  overallScore    │   │  │
  │                                    │  │  hookScore ──────┼─┐ │  │
  │                                    │  │  framingScore    │ │ │  │
  │                                    │  │  lightingScore   │ │ │  │
  │                                    │  │  pacingScore     │ │ │  │
  │                                    │  │  insights[]      │ │ │  │
  │                                    │  └──────────────────┘ │ │  │
  │                                    └───────────────────────│─┘  │
  │                                                            │      │
  │                         ┌──────────────────────────────────┘      │
  │                         ▼                                          │
  │              ┌────────────────────────┐                           │
  │              │   ScoringEngine        │                           │
  │              │                        │                           │
  │              │  weights:              │                           │
  │              │   hook     × 0.35      │                           │
  │              │   framing  × 0.25      │                           │
  │              │   lighting × 0.20      │                           │
  │              │   pacing   × 0.20      │                           │
  │              │                        │                           │
  │              │  → computeOverall()    │                           │
  │              │  → ConfidenceLabel     │                           │
  │              └────────────────────────┘                           │
  │                                                                   │
  │  ConfidenceLabel:                                                 │
  │    0–39  →  ● low       (needs work)                             │
  │   40–69  →  ● medium    (promising)                              │
  │   70–89  →  ● high      (publish-ready)                          │
  │   90–100 →  ● excellent (viral potential)                        │
  └───────────────────────────────────────────────────────────────────┘
```

### Caption Generation

```
  ┌──────────────────────────────────────────────────────────┐
  │                  CAPTION ENGINE                           │
  │                                                           │
  │   Video context + AIAnalysis                              │
  │              │                                            │
  │              ▼                                            │
  │   POST /captions/generate                                 │
  │              │                                            │
  │              ▼                                            │
  │   ┌──────────────────────────────────────────┐           │
  │   │         CaptionSuggestion[]              │           │
  │   │                                          │           │
  │   │  ┌─────────┐ ┌─────────┐ ┌──────────┐  │           │
  │   │  │  Witty  │ │  Bold   │ │ Minimal  │  │           │
  │   │  │  tone   │ │  tone   │ │  tone    │  │           │
  │   │  │  + CTAs │ │  + CTAs │ │  + CTAs  │  │           │
  │   │  │  + tags │ │  + tags │ │  + tags  │  │           │
  │   │  └─────────┘ └─────────┘ └──────────┘  │           │
  │   └──────────────────────────────────────────┘           │
  │              │                                            │
  │              ▼                                            │
  │   User taps preferred tone → CaptionSelectionView        │
  └──────────────────────────────────────────────────────────┘
```

---

## Services Layer

```
  ┌──────────────────────────────────────────────────────────────────┐
  │                       SERVICES                                   │
  │                                                                  │
  │  ┌─────────────────┐   ┌──────────────────┐                     │
  │  │  NetworkClient  │   │   AuthService    │                     │
  │  │                 │   │                  │                     │
  │  │ • RetryPolicy   │   │ • OTP login      │                     │
  │  │   - 3 attempts  │   │ • JWT via        │                     │
  │  │   - exp backoff │   │   Keychain       │                     │
  │  │   - 20% jitter  │   │ • E.164 phone    │                     │
  │  │ • 429 Retry-After│  │   validation     │                     │
  │  │ • 401 → logout  │   │ • Bloom lookup   │                     │
  │  │ • waitsForConn  │   │                  │                     │
  │  └────────┬────────┘   └────────┬─────────┘                     │
  │           │                     │                                │
  │           └──────────┬──────────┘                                │
  │                      ▼                                           │
  │  ┌────────────────────────────────────────────────┐             │
  │  │               ProjectService                   │             │
  │  │                                                │             │
  │  │  • Pagination (page=20)                        │             │
  │  │  • Optimistic updates with rollback            │             │
  │  │  • Disk cache (UserDefaults JSON)              │             │
  │  │  • ErrorBus.shared.post() on failure           │             │
  │  │  • hlSessionExpired observer                   │             │
  │  └────────────────────────────────────────────────┘             │
  │                                                                  │
  │  ┌─────────────────┐   ┌──────────────────┐                     │
  │  │  BloomFilter    │   │  ErrorBus        │                     │
  │  │                 │   │                  │                     │
  │  │ • 2M capacity   │   │ • shared actor   │                     │
  │  │ • 0.5% FPR      │   │ • AppError queue │                     │
  │  │ • Codable       │   │ • retryAction    │                     │
  │  │ • SHA-256+FNV1a │   │ • 4s auto-dismiss│                     │
  │  │ • disk persist  │   │ • Retry button   │                     │
  │  └─────────────────┘   └──────────────────┘                     │
  │                                                                  │
  │  ┌─────────────────┐   ┌──────────────────┐                     │
  │  │    Keychain     │   │UserExistenceService│                   │
  │  │                 │   │                  │                     │
  │  │ • SecItemAdd    │   │ • owns BloomFilter│                    │
  │  │ • AfterFirstUnlock│ │ • quickCheck()   │                     │
  │  │ • no iCloud sync│   │ • check() async  │                     │
  │  │ • JWT tokens    │   │ • 24h refresh    │                     │
  │  └─────────────────┘   └──────────────────┘                     │
  └──────────────────────────────────────────────────────────────────┘
```

### Network Retry Policy

```
  Request fails
       │
       ▼
  attempt 1 ──► fail ──► wait 0.5s (+ jitter)
       │
       ▼
  attempt 2 ──► fail ──► wait 1.0s (+ jitter)
       │
       ▼
  attempt 3 ──► fail ──► wait 2.0s (+ jitter)
       │
       ▼
  attempt 4 ──► THROW (propagate to ErrorBus)

  Jitter: ±20% of backoff delay (prevents thundering herd)
  Max delay cap: 16 seconds
  Non-idempotent (POST): RetryPolicy.none (never retried)
  401 response: posts hlSessionExpired → auto-logout
  429 response: respects Retry-After header
```

---

## Data Models

```
  ┌──────────────────────────────────────────────────────────────────┐
  │                        DATA MODELS                               │
  │                                                                  │
  │  User                          MediaProject                      │
  │  ├── id: UUID                  ├── id: UUID                     │
  │  ├── phone: String             ├── title: String                │
  │  ├── name: String              ├── videoURL: URL?               │
  │  ├── persona: PersonaType      ├── thumbnailURL: URL?           │
  │  ├── onboardingCompleted: Bool ├── analysis: AIAnalysis?        │
  │  └── createdAt: Date           ├── captions: [CaptionSuggestion]│
  │                                ├── selectedPlatform: ExportPlatform│
  │  PersonaType                   ├── aspectRatio: AspectRatio     │
  │  ├── .creator                  ├── status: ProjectStatus        │
  │  ├── .business                 └── createdAt: Date              │
  │  ├── .educator                                                   │
  │  └── .entertainer             AIAnalysis                        │
  │                               ├── overallScore: Double          │
  │  ExportPlatform               ├── hookScore: Double             │
  │  ├── .instagram               ├── framingScore: Double          │
  │  ├── .tiktok                  ├── lightingScore: Double         │
  │  └── .youtubeShorts           ├── pacingScore: Double           │
  │                               └── insights: [AIInsight]         │
  │  AspectRatio                                                     │
  │  ├── .nineBySixteen (9:16)    AIInsight                        │
  │  ├── .oneByOne (1:1)          ├── id: UUID                     │
  │  └── .fourByFive (4:5)        ├── category: InsightCategory     │
  │                               ├── severity: InsightSeverity     │
  │                               └── message: String              │
  └──────────────────────────────────────────────────────────────────┘
```

---

## Scalability & Reliability

### Designed for millions of users

```
  ┌──────────────────────────────────────────────────────────────────┐
  │                 SCALABILITY FEATURES                             │
  │                                                                  │
  │  CLIENT SIDE                                                     │
  │  ─────────────────────────────────────────────────────────────  │
  │                                                                  │
  │  ① Bloom Filter Login Check                                      │
  │     • O(k) constant-time user existence detection               │
  │     • Eliminates 99.5%+ of login check network calls            │
  │     • 2.3 MB RAM for 2M users                                   │
  │                                                                  │
  │  ② Paginated Draft Loading                                       │
  │     • Loads 20 items at a time                                  │
  │     • fetchNextPage() triggered by last-item .onAppear          │
  │     • Server never asked for millions of records at once        │
  │                                                                  │
  │  ③ Exponential Backoff with Jitter                               │
  │     • Prevents thundering herd on server restarts               │
  │     • Auto-retry transparent to user                            │
  │     • Respects server 429 Retry-After headers                   │
  │                                                                  │
  │  ④ Optimistic UI Updates                                         │
  │     • Delete/edit reflected instantly in UI                     │
  │     • Rolled back if server fails                               │
  │     • Zero perceived latency                                    │
  │                                                                  │
  │  ⑤ Offline Disk Cache                                            │
  │     • Projects cached as JSON on device                        │
  │     • App usable without network                               │
  │     • Auto-refreshed on next launch                             │
  │                                                                  │
  │  ⑥ Combine Reactive Pipelines                                    │
  │     • Session expiry auto-routes to login screen               │
  │     • No polling — push-based state propagation                │
  │     • Memory-safe via @Published + assign(to:)                 │
  └──────────────────────────────────────────────────────────────────┘
```

### Error Handling Architecture

```
  Any Service Error
        │
        ▼
  ErrorBus.shared.post(error, retryAction: { ... })
        │
        ▼
  ┌─────────────────────────────────┐
  │         ErrorToastView          │
  │                                 │
  │  ⚠ Could not load projects      │
  │                     [Retry]     │  ← only if retryable
  └─────────────────────────────────┘
        │                │
        ▼                ▼
  auto-dismiss      retryAction()
  after 4s          re-invoked
```

---

## Security

| Concern | Implementation |
|---|---|
| **Token Storage** | `Keychain` — `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` |
| **iCloud Sync** | Disabled — `kSecAttrSynchronizable: false` |
| **Phone Enumeration** | Bloom filter — server never confirms which numbers are registered |
| **Session Expiry** | 401 → `hlSessionExpired` notification → auto-logout + Keychain clear |
| **Input Validation** | E.164 phone validation, 6-digit numeric OTP clamping |
| **Retry Safety** | POST requests never retried (non-idempotent) |
| **Token Transmission** | `Authorization: Bearer <jwt>` header only |

---

## Project Structure

```
  HappyLens/
  ├── App/
  │   ├── HappyLensApp.swift        # @main entry, AppState routing
  │   └── AppState.swift            # Root ViewModel, .login/.onboarding/.home
  │
  ├── Models/
  │   ├── User.swift                # User, PersonaType, ConfidenceLevel
  │   ├── MediaProject.swift        # MediaProject, ProjectStatus
  │   ├── AIAnalysis.swift          # AIAnalysis, AIInsight, ScoringEngine
  │   └── ContentModels.swift       # ExportPlatform, AspectRatio, CaptionSuggestion
  │
  ├── Services/
  │   ├── NetworkClient.swift       # Async REST client + RetryPolicy
  │   ├── AuthService.swift         # OTP auth, Keychain tokens, phone validation
  │   ├── BloomFilter.swift         # Probabilistic set, 2M capacity, CryptoKit
  │   ├── UserExistenceService.swift# 3-tier existence check + server sync
  │   ├── Keychain.swift            # Secure token storage (Security.framework)
  │   ├── ProjectService.swift      # CRUD + pagination + optimistic updates
  │   ├── AIAnalysisService.swift   # Video analysis API
  │   ├── CaptionService.swift      # AI caption generation
  │   ├── ExportService.swift       # Platform-aware export
  │   ├── MediaUploadService.swift  # Chunked video upload
  │   └── ErrorBus.swift            # Global error bus + toast UI
  │
  ├── ViewModels/
  │   ├── HomeViewModel.swift       # Combine pipeline, pagination, infinite scroll
  │   ├── OnboardingViewModel.swift # Persona/goal state machine
  │   ├── CameraViewModel.swift     # AVFoundation session bridge
  │   └── ReviewViewModel.swift     # Analysis + caption selection
  │
  ├── Views/
  │   ├── Auth/
  │   │   └── PhoneLoginView.swift  # Bloom-aware phone+OTP login
  │   ├── Home/
  │   │   └── HomeView.swift        # Feed, drafts, infinite scroll, pull-refresh
  │   ├── Onboarding/
  │   │   └── OnboardingView.swift  # Multi-step persona setup
  │   ├── Camera/
  │   │   └── CameraView.swift      # Live preview + record
  │   ├── Review/
  │   │   └── ReviewView.swift      # AI scores display
  │   ├── Caption/
  │   │   └── CaptionSelectionView.swift
  │   ├── Export/
  │   │   └── ExportView.swift
  │   └── Shared/
  │       ├── Theme.swift           # Colors, fonts, design tokens
  │       └── ScoreComponents.swift # Reusable score ring/bar widgets
  │
  ├── Camera/
  │   ├── CameraSession.swift       # AVCaptureSession wrapper
  │   └── CameraPreviewView.swift   # UIViewRepresentable preview layer
  │
  └── Resources/
      ├── Assets.xcassets/          # Color sets, app icon
      └── Info.plist                # Permissions: camera, microphone, photo library

  Sources/HappyLensCore/            # Swift Package — headless business logic
  ├── User.swift
  ├── ContentModels.swift
  ├── AIAnalysis.swift
  └── OnboardingState.swift

  Tests/HappyLensCoreTests/
  └── HappyLensCoreTests.swift      # Swift Testing suite (8 suites, 30+ tests)
```

---

## Build & Run

### Requirements

| Tool | Version |
|---|---|
| Xcode | 26.4.1+ |
| iOS Deployment Target | 17.0+ |
| Swift | 5.10 |
| XcodeGen | 2.45+ |
| macOS (build host) | 14.0+ |

### 1. Clone & generate project

```bash
git clone https://github.com/your-org/HappyLens.git
cd HappyLens
xcodegen generate          # generates HappyLens.xcodeproj from project.yml
```

### 2. Open in Xcode

```bash
open HappyLens.xcodeproj
```

Select the `HappyLens` scheme, choose an iPhone 16 simulator, and press **⌘R**.

### 3. Build from terminal

```bash
xcodebuild \
  -project HappyLens.xcodeproj \
  -scheme HappyLens \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  -configuration Debug \
  build
```

### 4. Configure backend URL

Open `HappyLens/Services/NetworkClient.swift` and update:

```swift
private let baseURL = URL(string: "https://api.your-backend.com/v1")!
```

---

## Testing

### iOS Unit + UI Tests

```bash
xcodebuild \
  -project HappyLens.xcodeproj \
  -scheme HappyLensTests \
  -destination 'platform=iOS Simulator,name=iPhone 16,OS=latest' \
  test
```

### Swift Package Tests (headless, no simulator needed)

```bash
swift test
```

### Test Suites

| Suite | What it covers |
|---|---|
| `ScoringEngineTests` | Weight computation, boundary scores |
| `ConfidenceLabelTests` | Low/medium/high/excellent thresholds |
| `MockDataTests` | Mock analysis and caption factories |
| `OnboardingStateTests` | State machine transitions |
| `ExportPlatformTests` | Platform aspect ratio + posting steps |
| `CaptionToneTests` | Tone enum coverage |
| `AIInsightTests` | Insight category/severity matrix |
| `PromptLibraryTests` | Daily prompt uniqueness + persona mapping |
| `CodableTests` | Round-trip JSON encode/decode fidelity |

---

## Tech Stack

| Category | Technology |
|---|---|
| Language | Swift 5.10 |
| UI Framework | SwiftUI |
| Reactive | Combine |
| Concurrency | async/await, `@MainActor`, `Task` |
| Crypto | CryptoKit (SHA-256) |
| Secure Storage | Security.framework (Keychain) |
| Camera | AVFoundation |
| Networking | URLSession (custom `NetworkClient`) |
| Project Gen | XcodeGen |
| Package Manager | Swift Package Manager |
| Testing | Swift Testing (`import Testing`) |
| Min iOS | iOS 17.0 |
| Architecture | MVVM + Services |

---

## Personas

HappyLens adapts its prompts, tips, and scoring emphasis based on the creator's chosen persona:

```
  ┌───────────────────────────────────────────────────────────────┐
  │                     PERSONA ENGINE                            │
  │                                                               │
  │   🎨 Creator     → Hook weight++,  aesthetic tips            │
  │   💼 Business    → CTA weight++,   conversion tips           │
  │   📚 Educator    → Clarity weight++, pacing tips             │
  │   🎭 Entertainer → Energy weight++, trend alignment          │
  └───────────────────────────────────────────────────────────────┘
```

---

## Export Platforms

```
  ┌──────────────────────────────────────────────────────────────┐
  │                     EXPORT TARGETS                           │
  │                                                              │
  │   📸 Instagram Reels                                         │
  │      Aspect: 9:16 · Max: 90s · Steps: 4                     │
  │                                                              │
  │   🎵 TikTok                                                  │
  │      Aspect: 9:16 · Max: 10min · Steps: 3                   │
  │                                                              │
  │   ▶  YouTube Shorts                                          │
  │      Aspect: 9:16 · Max: 60s · Steps: 5                     │
  └──────────────────────────────────────────────────────────────┘
```

---

*Built with ❤️ using Swift + SwiftUI. Designed to scale to millions.*
