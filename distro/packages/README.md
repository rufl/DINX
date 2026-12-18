# Roster Package Refresh Summary

All 20 roster packages have been successfully refreshed to their latest upstream releases. Key updates:

| Package | Old | New |
|---------|-----|-----|
| audionaut | 1.8.0 | 1.9.0 |
| eurooffice | 0.17.48-alpha | 0.18.14-alpha |
| bc250-control-center | 1.22.10 | 1.23.1 |
| dinx-noto-latin | 2026.11.01 | 2026.12.01 |
| patchy | 1.43 | 1.55 |

**Script improvements** (`scripts/refresh_package_sources.py`):
- Handle non-version tags from `/releases/latest`
- Handle prereleases without `.N` suffix (e.g. `v0.18.14-alpha`)
- Gracefully skip invalid tags from tag listings

**New package added**: `paintfe` 1.5.11 with source recipe.