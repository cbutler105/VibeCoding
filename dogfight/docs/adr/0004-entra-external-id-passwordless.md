# ADR-0004: Passwordless identity with Microsoft Entra External ID
**Status:** Proposed (confirm with the club) • **Date:** 2026-12-08

**Decision.** Use Entra External ID for customer identities. Players sign in with an email one-time passcode (no password to remember), and the session lasts about 30 days on their phone. Admins must use passkeys or MFA. Roles (`Admin`, `Player`) are app roles in the token, mapped to server-side authorization policies. Viewer access to the leaderboard uses an unguessable, revocable read-only link.

**Why.** There's no password storage, it has a free tier for a club, it uses standard OpenID Connect (MSAL.js), and it fits Microsoft security practice.

**Alternative.** ASP.NET Core Identity with magic links (more code to own and secure).
