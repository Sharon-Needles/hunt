# CLAUDE.md — hunt.sh

This file provides guidance to Claude Code when working with hunt.sh.

---

## What This Tool Does

**hunt.sh** is a 17-phase modular orchestrator for bug bounty hunting. It takes a domain list and runs a coordinated series of reconnaissance, vulnerability scanning, and exploitation phases—each can run standalone. The tool tracks progress in JSON manifests, supports resumption after interruption, and produces findings tagged with Bugcrowd/HackerOne VRT severity.

Common use: `hunt --target "Acme Corp" --domains domains.txt --platform bugcrowd` runs all 17 phases in sequence, producing a timestamped output directory with findings consolidated by severity.

---

## Key Concepts

- **Phases**: 17 independent scanning phases (recon → nuclei → XSS → SQLi → etc.) that can run in any order
- **Manifest**: JSON file (`manifest.json`) that tracks which phases completed, timing, and exit status
- **Deduplication**: Uses `submitted_findings.txt` to prevent re-reporting the same issue to the same program
- **VRT**: Bugcrowd Vulnerability Rating Taxonomy — findings tagged P1 (critical) through P5 (info only)
- **Resume**: Can stop at any phase and resume later; manifest remembers what's done
- **Library**: All phases source `lib.sh` for shared functions (logging, dedup, arg parsing)

---

## Architecture

### Main Entry Point: hunt.sh
Orchestrator that:
1. Parses CLI args or enters interactive mode
2. Creates output directory with timestamp: `Target_Name_YYYYMMDD_HHMMSS/`
3. Generates initial `manifest.json` with phase list
4. Calls each phase script in order (or skips completed phases if resuming)
5. Aggregates findings into `findings.txt` and severity-specific files
6. Produces `report.md` for submission

**Key variables:**
- `TARGET_NAME` — user-provided target identifier
- `DOMAINS_FILE` — input domains list
- `OUT_DIR` — output directory base (default: `./hunts`)
- `HUNT_DIR` — directory where hunt.sh lives (uses readlink to find it)
- `MANIFEST_FILE` — `${OUT_DIR}/manifest.json`

### Phase Scripts: scripts/*.sh
Each phase script:
- Sources `lib.sh` for shared functions
- Accepts `-d domain` or `--domains FILE` and `-o outdir` args
- Produces output files in predictable locations
- Returns 0 on success, 1 on failure
- Can be run standalone: `./scripts/vuln_xss.sh -d example.com -o ./results`

**Example phase structure:**
```bash
#!/usr/bin/env bash
source "$(dirname "$0")/../lib.sh"

SCRIPT_NAME="Phase Name"
SCRIPT_DESC="What this phase does"

# Runs dalfox XSS scan on domains
# Usage: ./vuln_xss.sh -d example.com -o ./out
```

### Shared Library: lib.sh
Provides:
- **Logging**: `log()`, `warn()`, `err()`, `info()` with colors
- **Phase tracking**: `phase_start()`, `phase_end()`, manifest updates
- **Argument parsing**: `parse_common_args()` sets `DOMAIN`, `DOMAINS_FILE`, `OUT_DIR`
- **Dedup**: `is_duplicate()`, `mark_duplicate()` against `submitted_findings.txt`
- **Tool checks**: `check_tool()`, `check_bheh()` for dependency validation
- **File management**: `require_file()`, `count_lines()`

---

## When to Use This Tool

### Ideal Use Cases
- Systematic recon across a program's full scope (50-200 domains)
- Multi-phase deep-dive on single target with all 17 phases
- Generating evidence for a bug bounty report
- Testing new vulnerability patterns on known targets
- Comparing findings across multiple runs (via manifest comparison)

### With Other Tools
- **Before**: Run `social.sh` first to identify SE surfaces, `cve.sh` to check versions
- **After**: Feed phase 3 (`phase_3_sweep.json`) to `api.sh` for deeper API testing
- **Parallel**: Can run alongside `cache.sh` on same domains (different output dirs)

### When NOT to Use
- If you only need **one vulnerability type** — run the specific phase script directly: `./scripts/vuln_xss.sh -d example.com -o ./out`
- If target is **off-scope** — always read program brief scope first
- If you **lack permission** — only use on explicitly authorized targets
- For **emergency scanning** (live incident) — too slow, use faster scanners

---

## Common Tasks

### Full Hunt on Scope List (Standard Flow)
```bash
hunt --target "Acme Corp" --domains scope.txt --platform bugcrowd
```
**Output**: Creates `./hunts/Acme_Corp_TIMESTAMP/` with all phases.
**Timeline**: 15-30 min for 50 domains (depends on threads, target responsiveness).
**Check results**: `cat ./hunts/Acme_Corp_*/findings.txt | grep SUBMIT`

### Resume Interrupted Hunt
```bash
hunt --resume ./hunts/Acme_Corp_20260423_120000
```
Checks `manifest.json`, resumes from last incomplete phase.
**Uses**: Same output directory, appends new findings.

### Run Single Phase Standalone
```bash
./scripts/vuln_xss.sh -d example.com -o ./results
./scripts/recon_subdomain.sh --domains scope.txt -o ./results
```
**Why**: Test a phase, quick one-domain scan, or integrate into custom pipeline.

### Skip Expensive Phases (Quick Recon Only)
```bash
hunt --target "Quick" --domains scope.txt --phases "1,2,3,4,17"
```
Phases: recon → WAF → sweep → nuclei → report (skips XSS, SQLi, etc.).
**Time**: 3-5 minutes.

### Generate Report from Existing Hunt
```bash
hunt --resume ./hunts/Acme_Corp_20260423_120000 --report-only
```
Consolidates findings into `report.md` without re-scanning.
**Use**: After reviewing, to generate cleaner Markdown report.

### Run with Custom Threads
```bash
hunt --target "Big" --domains large.txt --threads 100
```
Higher threads = faster but more CPU/RAM/network load.
**Safe range**: 10-80 threads (30 is default, balanced).

### Check Hunt Status Without Running
```bash
cat ./hunts/Acme_Corp_20260423_120000/manifest.json | jq '.'
```
Pretty-prints phase status, timing, exit codes.

---

## Key Functions in lib.sh

When adding new phases or debugging:

```bash
# ── LOGGING (always use these, not echo) ──────────────────
log "Success message"                  # Green [+]
warn "Warning: this is notable"        # Yellow [!]
err "Error: something broke"           # Red [✗]
info "Informational message"           # Cyan [*]
phase_header 5 "SQL Injection"         # Fancy phase separator

# ── ARGUMENT PARSING (in phase scripts) ───────────────────
parse_common_args "$@"    # Populates: DOMAIN, DOMAINS_FILE, OUT_DIR, THREADS
# Then access: if [ -n "$DOMAINS_FILE" ]; then ... fi

# ── FILE HANDLING ──────────────────────────────────────────
require_file "$domains_file" "domains file"   # Exit if missing
count_lines "$file"                           # Returns line count

# ── TOOL CHECKS ────────────────────────────────────────────
check_tool "nuclei" && echo "nuclei found" || echo "install it"
check_bheh "evilwaf/evilwaf.py" || warn "BHEH tool missing"

# ── DEDUPLICATION ──────────────────────────────────────────
is_duplicate "example.com/admin" && echo "already reported" || true
mark_duplicate "example.com/admin — Admin unauth"

# ── MANIFEST / PHASE TRACKING ──────────────────────────────
phase_start "vuln_xss"              # Mark phase as running
phase_end "vuln_xss" 0              # Mark as done (exit code 0)
# (Manifest is auto-updated)
```

---

## Adding a New Phase

### Step 1: Create Phase Script
Create `scripts/new_phase.sh`:
```bash
#!/usr/bin/env bash
source "$(dirname "$0")/../lib.sh"

SCRIPT_NAME="New Phase Name"
SCRIPT_DESC="What this phase discovers"

script_usage() {
    echo "Usage: $SCRIPT_NAME -d DOMAIN [OPTIONS]"
    echo "Scans for [vulnerability type]"
    echo ""
    echo "Options:"
    echo "  -d, --domain DOMAIN     Single domain"
    echo "  --domains FILE          File with domains"
    echo "  -o, --out DIR           Output directory"
    echo "  -t, --threads N         Parallel threads"
}

parse_common_args "$@"

# Phase logic here
# Examples:
# - Run tool on domain(s)
# - Check results
# - Log findings with: log "Found: example.com:8080"

# Output findings to $OUT_DIR/phase_X_name.txt
# or check dedup first: is_duplicate "example.com:8080/path" && continue

exit 0
```

### Step 2: Test Standalone
```bash
chmod +x scripts/new_phase.sh
./scripts/new_phase.sh -d example.com -o ./test_out
cat ./test_out/phase_X_name.txt
```

### Step 3: Add to hunt.sh
In `hunt.sh`, add phase to the orchestrator:
1. Add to manifest's phase list
2. Call script in phase sequence (inside main loop)
3. Check exit code and handle failure
4. Parse output for findings consolidation

### Step 4: Update README.md
Add to Features section and Output Structure.

---

## Debugging & Troubleshooting

### Enable Full Debug Output
```bash
DEBUG=1 hunt --target "Test" --domains test.txt 2>&1 | tee full_debug.log
```
Shows every command before execution (bash `set -x`).

### Check Tool Availability
```bash
bash -c 'source lib.sh; check_tool "nuclei" && echo "✓ found" || echo "✗ missing"'
```

### Inspect Manifest Status
```bash
cat ./hunts/Target_TIMESTAMP/manifest.json | jq '.phases[] | {name, status, exit_code}'
```
Shows which phases completed, which failed.

### View Execution Timeline
```bash
tail -50 ./hunts/Target_TIMESTAMP/timeline.log
```
Timestamps show when each phase started/ended.

### Validate Output Format
```bash
ls -lh ./hunts/Target_TIMESTAMP/phase_*.txt
wc -l ./hunts/Target_TIMESTAMP/findings.txt
```

### Run Single Phase with Verbose Output
```bash
bash -x ./scripts/vuln_xss.sh -d example.com -o ./test_debug 2>&1 | head -100
```

---

## Performance Tuning

### For Speed (Quick Recon)
```bash
hunt --target "Quick" --domains 10.txt --threads 80 --phases "1,2,3,4,17"
```
- High threads (80), skip expensive phases (nuclei, race conditions)
- Expected: 3-5 minutes for 10 domains

### For Thoroughness (Full Coverage)
```bash
hunt --target "Deep" --domains scope.txt --threads 30
```
- Default threads (30), all phases
- Expected: 20-30 min for 50 domains

### For Reliability (Large Scope)
```bash
hunt --target "Large" --domains 200_domains.txt --threads 15
```
- Low threads (15), might skip memory-heavy phases
- Expected: 45-60 min for 200 domains

### Resume with Reduced Load (OOM Issue)
```bash
hunt --resume ./hunts/Target_TIMESTAMP --threads 10
```
If phase was killed for OOM, resume with lower threads.

---

## Integration with Other Tools

### Feeding to social.sh
```bash
# Phase 3 output contains live domains
cat ./hunts/Target_*/phase_3_live_hosts.txt | \
  awk '{print $1}' | sort -u > live.txt

social --target "Target" --domains live.txt --platform bugcrowd
```

### Feeding to api.sh
```bash
# Extract API endpoints from phase 3 & 5
cat ./hunts/Target_*/phase_3_sweep.json | jq '.[] | .url' | \
  grep -i '/api/' > api_endpoints.txt

api --target "Target" -u api_endpoints.txt --platform bugcrowd
```

### Combining Multiple Hunts
```bash
# Deduplicate findings across programs
cat ./hunts/*/findings.txt | sort -u > all_findings.txt
```

---

## Common Issues & Fixes

| Issue | Cause | Fix |
|-------|-------|-----|
| "Missing: nuclei" | Tool not installed | `sudo pacman -S nuclei` |
| "Permission denied" on output | hunt/hunts dir not writable | `chmod 755 ./hunts` |
| Phase hangs for 5+ min | Tool is slow or domain unresponsive | `Ctrl+C`, increase `--threads 10` |
| Out of memory | Too many threads + large domains | `hunt --resume ... --threads 15` |
| Can't resume — "not found" | Wrong directory name | `ls ./hunts` and copy exact name |
| No findings generated | All domains off-scope or dead | Check if `curl -sk https://domain.com` works |
| Duplicate submissions | `submitted_findings.txt` corrupted | `git checkout submitted_findings.txt` |

---

## File Formats

### Manifest (manifest.json)
```json
{
  "target": "Acme Corp",
  "started": "2026-04-23T12:00:00Z",
  "phases": [
    {
      "name": "recon",
      "status": "completed",
      "exit_code": 0,
      "duration_seconds": 120,
      "findings": 45
    },
    {
      "name": "nuclei",
      "status": "running",
      "exit_code": null
    }
  ]
}
```

### Findings Format (findings.txt)
```
[SUBMIT:P1] example.com/admin — Unauthenticated admin panel access
[SUBMIT:P2] example.com:8080 — SSRF via webhook parameter
[REVIEW:P4] example.com — Missing HSTS header (may be excluded)
[DO_NOT_SUBMIT:P5] example.com — Old server version disclosure
```

---

## License & Attribution

MIT — See repository root.

Part of Sharon-Needles' OSINT toolkit for bug bounty research.
