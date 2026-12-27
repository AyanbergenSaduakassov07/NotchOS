# Security Policy

## Local-First & Zero Telemetry Guarantee

NotchOS runs **100% locally** on your Mac:
- **No analytics, no crash-reporting servers, no remote telemetry.**
- **Audio & Screen permissions** are used strictly for live local visualization, per-app volume control, and user-initiated assistant captures—never recorded or uploaded.
- **LLM Usage tracking** reads local provider state / configured local credentials only when enabled.

## Reporting a Vulnerability

If you discover a security or privacy issue (such as unintended permission escalation, pasteboard data leakage, or credential exposure), please report it privately via GitHub Security Advisories or by contacting the maintainer directly instead of opening a public issue.
