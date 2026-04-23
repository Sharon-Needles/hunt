# hunt.sh — 17-Phase Bug Bounty Hunting Orchestrator

**Modular bug bounty scanner that orchestrates 17 specialized phases from reconnaissance through exploitation and report generation. Supports resume/recovery, JSON manifest tracking, and Bugcrowd/HackerOne VRT categorization.**

---

## Features

### 17-Phase Pipeline
1. **Recon** — Subdomain enumeration (subfinder, amass, crt.sh)
2. **WAF Detection** — Detect and fingerprint WAF/protection
3. **Sweep** — HTTP probing with status codes, titles, tech stack (httpx)
4. **Nuclei** — Vulnerability scanning with 3,900+ templates
5. **Secrets** — Detect exposed API keys, credentials (gitleaks, trufflehog)
6. **XSS** — Cross-site scripting hunting (dalfox, custom payloads)
7. **SQLi** — SQL injection testing (ghauri, sqlmap, custom)
8. **SSRF** — Server-side request forgery detection
9. **Redirect** — Open redirect and CRLF injection (crlfuzz)
10. **Admin** — Admin panel discovery and access testing
11. **Misc** — Other common vulns (file upload, CORS, CSRF)
12. **Takeover** — Subdomain takeover detection (unclaimed domains)
13. **JWT** — JWT token algorithm confusion and weakness detection
14. **IDOR** — Insecure Direct Object Reference (requires two test accounts)
15. **Proto Pollution** — HTTP Parameter Pollution and proto pollution
16. **Race** — Race condition detection (limited concurrency testing)
17. **Report** — Consolidate findings into Markdown report

### Quality & Reliability
- **Resume support** — Stop and restart at any phase without losing progress
- **Deduplication** — Never re-reports same finding to same program
- **Phase timing** — JSON manifest tracks duration and status per phase
- **VRT-aware** — Findings tagged P1-P5 with Bugcrowd severity mapping
- **Error recovery** — Continues on tool failures, logs failures for review
- **Output manifest** — Machine-readable JSON for tool chaining

---

## Requirements

### Required Tools
Install on BlackArch/Arch:
```bash
sudo pacman -S subfinder httpx gau katana nuclei ffuf dalfox nmap curl jq
```

### Recommended (auto-installed if missing)
```bash
arjun crlfuzz commix nikto ghauri cariddi linkfinder secretfinder gitleaks trufflehog interactsh-client dnsx whatweb
```

### Optional (skipped if absent)
```bash
burpsuite zaproxy spiderfoot recon-ng
```

### Optional API Keys
Set as environment variables (all optional, phases skip if absent):
```bash
export SHODAN_API_KEY="your_key"        # IP intelligence
export HUNTER_API_KEY="your_key"        # Email harvesting
export GITHUB_TOKEN="your_token"        # Code search for leaks
export URLSCAN_API_KEY="your_key"       # Domain tech fingerprint
```

### System Requirements
- **Bash**: 5.x or later
- **RAM**: 4GB+ (8GB+ recommended for parallel phases)
- **Disk**: 10GB+ for large scans
- **Network**: Stable connection (tool respects rate limits)

---

## Installation

### Global Symlink (Recommended)
```bash
git clone https://github.com/Sharon-Needles/hunt
cd hunt

# Make globally accessible
sudo ln -s "$(pwd)/hunt.sh" /usr/local/bin/hunt

# Verify
hunt --help
```

### Local Use
```bash
cd hunt
./hunt.sh --help
./hunt.sh --target "Target Name" --domains domains.txt
```

---

## Quick Start

### Interactive Mode
```bash
hunt
```
Follow prompts:
1. Enter target name
2. Enter platform (bugcrowd/hackerone)
3. Choose which phases to run
4. Provide domains file
5. Watch output, findings saved to `./hunts/Target_TIMESTAMP/`

### CLI Mode (Fastest)
```bash
hunt --target "Acme Corp" --domains domains.txt --platform bugcrowd
```

### Resume Previous Hunt
```bash
hunt --resume ./hunts/Acme_Corp_20260423_120000
```

### Run Single Phase
```bash
./scripts/vuln_xss.sh -d example.com -o ./results
./scripts/recon_subdomain.sh --domains domains.txt -o ./results
```

---

## Usage

### Command-Line Reference

```
hunt.sh [OPTIONS]

Modes:
  (no args)                 Interactive mode
  --target NAME             Target name (e.g., "Acme Corp")
  --domains FILE            File with domains (one per line)
  --platform PLATFORM       bugcrowd | hackerone | (default: manual)
  --out DIR                 Output directory (default: ./hunts)
  --resume PATH             Resume from previous run directory

Phases:
  --phases "1,2,3"          Run specific phases (default: all)
  --skip-phase "5,6"        Skip these phases

Options:
  -t, --threads N           Thread count (default: 30)
  --depth N                 Pivot depth if applicable (default: 1)
  --no-dedup                Don't check submitted_findings.txt
  --report-only             Generate report without re-scanning
  -h, --help                Show this help
```

### Examples

**Scan all domains in Bugcrowd program:**
```bash
hunt --target "Target Corp" --domains scope.txt --platform bugcrowd
```

**Resume after interruption:**
```bash
hunt --resume ./hunts/Target_Corp_20260423_120000
```

**Quick reconnaissance only (phases 1-4):**
```bash
hunt --target "Quick Test" --domains quick.txt --phases "1,2,3,4"
```

**Full scan with more threads (careful on large scopes):**
```bash
hunt --target "Deep Dive" --domains large.txt --threads 60
```

**Generate report from previous hunt (no scanning):**
```bash
hunt --resume ./hunts/Target_Corp_20260423_120000 --report-only
```

**Run single phase on test domain:**
```bash
./scripts/vuln_xss.sh -d example.com -o ./test_out
./scripts/vuln_sqli.sh -d example.com -o ./test_out
```

---

## Output Structure

```
Target_Corp_20260423_120000/
├── README.txt              # Session summary & metadata
├── manifest.json           # Phase status, timing, results
├── timeline.log            # Timestamped execution log
│
├── [Phase 1-4] Recon & Sweep
├── phase_1_recon.txt       # Discovered subdomains
├── phase_2_waf.txt         # WAF detection results
├── phase_3_sweep.json      # HTTP probing results (JSON)
├── phase_3_live_hosts.txt  # Reachable targets list
│
├── [Phase 5-11] Vulnerability Scanning
├── phase_5_nuclei.txt      # Nuclei template matches
├── phase_5_secrets.txt     # Exposed credentials/keys
├── phase_6_xss.txt         # XSS findings
├── phase_7_sqli.txt        # SQL injection findings
├── phase_8_ssrf.txt        # SSRF endpoints
├── phase_9_redirect.txt    # Open redirect/CRLF
├── phase_10_admin.txt      # Admin panels discovered
├── phase_11_misc.txt       # Other findings
│
├── [Phase 12-16] Advanced
├── phase_12_takeover.txt   # Subdomain takeover
├── phase_13_jwt.txt        # JWT weaknesses
├── phase_14_idor.txt       # IDOR findings (requires auth)
├── phase_15_proto.txt      # Protocol pollution
├── phase_16_race.txt       # Race conditions
│
├── [Phase 17] Reporting
├── findings.txt            # Consolidated all findings
├── [SUBMIT:P1].txt         # Critical (immediate submission)
├── [SUBMIT:P2].txt         # High severity
├── [SUBMIT:P3].txt         # Medium severity
├── [REVIEW:P4].txt         # Manual review needed
├── [DO_NOT_SUBMIT:P5].txt  # Informational only
├── report.md               # Markdown report for Bugcrowd/H1
└── scope_validation.txt    # In-scope vs out-of-scope summary
```

### Key Files

| File | Purpose |
|------|---------|
| `manifest.json` | Machine-readable phase status & timing |
| `findings.txt` | All discoveries with VRT severity |
| `[SUBMIT:Px].txt` | Ready-to-submit findings by priority |
| `[DO_NOT_SUBMIT].txt` | P5/excluded findings (never submit) |
| `report.md` | Markdown ready for Bugcrowd/H1 |
| `timeline.log` | Execution timeline for debugging |

---

## Integration with Other Tools

### Input from
- **domains.txt** — One domain per line
- **urls.txt** — Full URLs if targeting specific endpoints
- **existing hunts/** — Can combine findings

### Output to
- **Burp Suite** — Import scope from phase_3_sweep.json
- **Maltego** — Export entities CSV (custom script)
- **recon-ng** — Import domains from findings
- **Custom reports** — Parse manifest.json for automation

### Chaining with Other OSINT Tools
- **social.sh** — Run first to identify SE surfaces
- **api.sh** — Run on API endpoints discovered here
- **cache.sh** — Probe cache/transport issues on sweep results
- **cloud.sh** — Scan cloud infrastructure from recon phase

---

## Performance Notes

- **Typical runtime**: 5-30 minutes (depends on scope size and thread count)
- **Default threads**: 30 (suitable for 50-100 domains)
- **Memory usage**: ~500MB-2GB active (spikes during phase 5 nuclei)
- **Network I/O**: Significant (rate-limited per tool's recommendations)
- **Disk space**: ~100-500MB per large hunt

### Speed Optimization

For **faster scans** (smaller scopes):
```bash
hunt --target "Test" --domains small.txt --threads 80 --phases "1,2,3,4,17"
```
Increase threads, skip expensive phases (nuclei, race conditions).

For **thorough scans** (larger scopes):
```bash
hunt --target "Full" --domains large.txt --threads 20 --skip-phase "16"
```
Lower threads, skip race conditions (requires timing precision).

---

## Workflow Example

### Typical Bug Bounty Session

1. **Get scope** from Bugcrowd/HackerOne:
   ```bash
   echo "example.com
   www.example.com
   api.example.com" > scope.txt
   ```

2. **Verify scope** is in-scope:
   - Check target list in program brief
   - Wildcard coverage: `*.example.com` is in-scope

3. **Run hunt**:
   ```bash
   hunt --target "Example Inc" --domains scope.txt --platform bugcrowd
   ```

4. **Monitor output**:
   ```bash
   tail -f ./hunts/Example_Inc_*/timeline.log
   ```

5. **Review findings** once complete:
   ```bash
   cat ./hunts/Example_Inc_*/findings.txt | grep "SUBMIT"
   ```

6. **Check report**:
   ```bash
   cat ./hunts/Example_Inc_*/report.md
   ```

7. **Submit to Bugcrowd/H1** (after reading Bugcrowd rules):
   - Copy findings from `[SUBMIT:Px].txt`
   - Use PoC from report.md
   - Reference timeline.log for reproducibility

---

## Troubleshooting

### "Missing: [tool]"
Tool is required but not installed.
```bash
sudo pacman -S [tool_name]
```

### "Permission denied" on output
Ensure hunt/hunts directory is writable:
```bash
touch ./hunts/test && rm ./hunts/test
chmod 755 ./hunts
```

### Phase hangs or takes too long
Reduce thread count:
```bash
hunt --resume ./hunts/Target_* --threads 10
```

### Out of memory during phase 5 (nuclei)
Nuclei is memory-intensive. Reduce threads or run lighter:
```bash
hunt --skip-phase "5" --target "Test" --domains scope.txt
```

### Can't resume — "Manifest not found"
Check exact directory name:
```bash
ls -la ./hunts/ | grep Target_
hunt --resume ./hunts/[EXACT_NAME]
```

### Tool output is silent
Enable debug:
```bash
bash -x hunt.sh --target "Test" --domains scope.txt 2>&1 | tee debug.log
```

---

## Tested On

- **OS**: BlackArch Linux (Arch-based), Ubuntu 22.04+
- **Bash**: 5.x
- **Tools tested**: subfinder v1.13+, httpx v1.4+, nuclei v3.7+
- **Concurrent domains**: 100-500 (tested with 50 threads)

---

## Deduplication & Submitted Tracking

The tool maintains `submitted_findings.txt` to avoid re-reporting:

```bash
# View submissions already made
cat ./submitted_findings.txt

# Add manual entry (e.g., after reporting)
echo "example.com/admin — Admin panel unauth" >> ./submitted_findings.txt

# Run with dedup disabled (dangerous — duplicates reported!)
hunt --no-dedup --target "Test" --domains scope.txt
```

---

## License

MIT License — See repository for full text.

---

## Support & Contributing

- **Issues**: Found a bug? Create an issue with output from `timeline.log`
- **Phases**: Want to add a new phase? See `scripts/README.md`
- **Integration**: Building something with hunt output? Check `manifest.json` format

---

## Disclaimer

**Use responsibly and only on targets with explicit written permission.** This tool is for authorized security testing only. Unauthorized access is illegal.

For bug bounty programs, ensure:
- Target is explicitly in "Targets" scope list
- Program brief is read completely
- No automated scanning restrictions apply
- Rate limits are respected
