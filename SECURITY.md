# Security Policy

## Reporting a vulnerability

Please do not report security vulnerabilities in public GitHub issues.

Use GitHub's private vulnerability reporting for this repository if it is enabled. Otherwise, contact the repository maintainer privately through GitHub.

Please include:
- A clear description of the issue and its impact.
- Steps to reproduce, without accessing or modifying other people's data.
- Any suggested mitigation.

Do not publish credentials, access tokens, personal information, or exploit details before a fix is available.

## Security basics

- Never commit Supabase service-role keys or OAuth client secrets.
- Keep Row Level Security enabled on all user data tables.
- Grant admin privileges only through a trusted Supabase dashboard/SQL session.
- Rotate any credential that is accidentally exposed.
