# ADR-0002: React + TypeScript PWA front end
**Status:** Accepted • **Date:** 2026-12-08

**Options.** (A) React + TypeScript PWA, (B) Blazor WebAssembly / Blazor Web App, (C) .NET MAUI native apps, (D) React Native.

**Decision.** Option A.

**Why.** It runs on iPhone, iPad and desktop from one codebase without app stores. It has mature offline support (service worker + IndexedDB), the most accessible component libraries (Radix), and keyboard and touch drag and drop (dnd-kit). It's the stack where GitHub Copilot produces the most accurate code. TypeScript's type system is familiar to a C# developer. Blazor would keep everything in C#, but it has a heavier mobile payload and weaker offline/PWA support. Native apps add app-store overhead with no user benefit for this scope.

**Consequences.** Two languages (C# and TypeScript). This is mitigated by a generated API client, shared validation rules, and strict lint and type checks in CI.
