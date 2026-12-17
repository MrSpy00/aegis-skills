---
name: aegis-cybersec
description: Master router for cybersecurity, offensive security, reverse engineering and CTF workflows. Use when the task involves pentesting, hacking, red teaming, vulnerability assessment, exploit development, malware analysis, reverse engineering, CTF, OSINT, threat modeling, forensics, mobile/APK testing, network or cloud security, or when the right security skill, MCP server or CLI tool needs to be selected.
version: 1.0.0
author: aegisCode
---

# aegis-cybersec — Security Router

This skill routes cybersecurity, offensive security, reverse-engineering and CTF tasks to
the right specialized skill, MCP server, or CLI toolchain without guessing paths or
reinventing workflows. **Read the routing table, pick one primary skill, then load it.**

## 0. Hard gate — read before acting

Every task in this domain needs a target you are authorised to test. Before any scan,
exploit, credential attack or data extraction, confirm:

- who owns the target and that you have written permission, or it is your own asset,
  a lab/CTF, or a bug-bounty program in scope;
- what is explicitly **out** of scope (third-party SaaS, production data, other tenants);
- whether the action is read-only recon, intrusive testing, or destructive.

If scope is unclear, ask once and use the least intrusive option meanwhile
(`pentest-checklist` → `ops/scope-contract.md`). Client authorisation is a
trust boundary and is never skipped. Report findings defensively and
privately.

---

## 1. Routing table — task → primary skill

Load the primary skill with `skill`. Load 2–3 secondaries only when the task truly spans them.

### Execution & methodology
| Task | Primary | Then |
|---|---|---|
| Multi-stage engagement, whole attack path | `attack-chain` | `pentest-checklist`, `threat-modeling` |
| Planning a pentest / scoping / rules of engagement | `pentest-checklist` | `attack-tree-construction` |
| Tool command reference while testing | `pentest-commands` | `pentest-tools` |
| Managed/sandboxed remote pentest (no local Docker) | `managed-pentesting-with-strix` | `docs-generator` |
| Threat model a system before testing | `threat-modeling` | `stride-threat-modeling`, `attack-tree-construction` |
| STRIDE workshop with a team | `stride-threat-modeling` | `stride-analysis-patterns` |
| Red-team an AI/LLM/agent system | `ai-red-teaming` | `llm-security`, `mcp-server-security` |

### Web & API
| Task | Primary | Then |
|---|---|---|
| End-to-end OWASP Top 10 web test | `web-security-testing` | `top-web-vulnerabilities` |
| Burp Suite driven testing | `burp-suite-testing` | `web-security-testing` |
| REST/GraphQL/WebSocket/SOAP API | `api-security` | `hunt-api-misconfig`, `hunt-graphql`, `hunt-grpc` |
| SQL injection | `sqlmap-database-pentesting` | `hunt-sqli` |
| XSS / HTML injection | `xss-html-injection` | `hunt-xss`, `hunt-dom`, `html-injection-testing` |
| IDOR / access control | `idor-testing` | `hunt-idor`, `hunt-auth-bypass` |
| SSRF, XXE, traversal, CSRF, OAuth, JWT | `hunt-ssrf` / `hunt-xxe` / `file-path-traversal` / `hunt-csrf` / `hunt-oauth` | `hunt-session` |
| Cache poisoning, request smuggling, race conditions | `hunt-cache-poison` / `hunt-race-condition` | `hunt-business-logic` |
| Subdomain takeover, asset discovery | `hunt-subdomain` | `offensive-osint` |
| CI/CD pipeline attack | `hunt-cicd` | `supply-chain-security` |
| Bulk vulnerability hunting by class | `hunt-misc` | the specific `hunt-*` for the class |

### Host, identity, network
| Task | Primary | Then |
|---|---|---|
| Linux privesc | `linux-privilege-escalation` | `pentest-commands` |
| Windows privesc | `windows-privilege-escalation` | `windows-ad` |
| Active Directory / Kerberos / ADCS / NTLM relay | `windows-ad` | `active-directory-attacks` |
| Microsoft 365 / Entra ID | `m365-entra-attack` | `identity-federation` |
| Okta / SSO / SAML / OIDC | `okta-attack` / `identity-federation` | `hunt-oauth` |
| Kubernetes / cloud containers | `kubernetes-pentesting` | `cloud-k8s` |
| Databases (Postgres/MySQL/MSSQL/Mongo/Redis) | `database-security` | `sqlmap-database-pentesting` |
| Mail (SMTP relay, SPF/DKIM/DMARC, BEC) | `smtp-penetration-testing` / `email-security` | `threat-intelligence` |
| SSH | `ssh-penetration-testing` | `linux-privilege-escalation` |
| Wi-Fi / RF | `wifi-wireless` / `radio-sdr` | `hardware-security` |
| OT/ICS/SCADA | `ot-ics` | `hardware-security` |
| Firmware / IoT | `firmware-pentest` | `hardware-security`, `binary-analysis-patterns` |
| Desktop thick client | `thick-client` | `protocol-reverse` |
| Browser extension | `browser-extension-reverse` | `js-reverse` |
| Supply chain / SBOM / artefact provenance | `supply-chain-security` | `model-supply-chain-security` |
| Exploit a known CVE in a patch | `patch-diff-exploit` | `binary-diff` |

### Reverse engineering & binaries
| Task | Primary | Then |
|---|---|---|
| Unknown target, entry point unclear | `reverse-skill-router` | — |
| General RE methodology | `reverse-engineering` | `reverse-engineer` |
| Shipped app / binary / package investigation (REA engine) | `reverse-engineer-anything` | `ghidra-reverse` |
| Ghidra GUI or headless decompilation | `ghidra-reverse` | `binary-analysis-patterns` |
| Binary Ninja HLIL analysis | `binary-ninja-reverse` | `binary-analysis-patterns` |
| radare2/rizin CLI | `radare2` | `binary-analysis-patterns` |
| Cross-version symbol migration after an update | `binary-diff` | `patch-diff-exploit` |
| .NET / C# / obfuscated managed code | `dotnet-reverse` | `binary-analysis-patterns` |
| Stripped Go or Rust binary | `go-rust-reverse` | `binary-analysis-patterns` |
| macOS / Mach-O / codesign | `macos-reverse` | `binary-analysis-patterns` |
| Front-end JS signature chain / encrypted params | `js-reverse` | `protocol-reverse` |
| Custom protocol, protobuf/gRPC, PCAP recovery | `protocol-reverse` | `protocol-reverse-engineering`, `wireshark-analysis` |
| Android APK unpack / smali / repack | `apk-reverse` | `mobile-reverse`, `frida-17` |
| Android/iOS runtime instrumentation | `mobile-reverse` | `frida-17`, `android-pentesting-tricks` |
| Android app pentest playbook | `android-pentesting-tricks` | `mobile-reverse` |
| Exploit after RE (pwn) | `pwn-chain` | `binary-analysis-patterns` |
| Malware triage / IOC / YARA / Sigma | `malware-analysis` | `digital-forensics`, `threat-hunting` |
| EDR internals / hook bypass research | `edr-bypass-re` | `malware-analysis` |
| Memory/disk/PCAP forensics | `digital-forensics` | `wireshark-analysis` |
| Source-code audit / SAST | `code-audit` | `semgrep-rule-creator` |
| Write a Semgrep rule | `semgrep-rule-creator` | `code-audit` |

### CTF
| Task | Primary |
|---|---|
| Unknown CTF challenge type | `ctf-sandbox` |
| Web / HTTP / JWT / SSTI / SSRF | `ctf-web` |
| Binary, packed, VM, anti-debug | `ctf-reverse` |
| OSINT, geolocation, image, DNS | `ctf-osint` |
| pwn / heap / ROP | `pwn-chain` |

### OSINT & intel
| Task | Primary | Then |
|---|---|---|
| External recon, asset + employee mapping | `offensive-osint` | `osint-methodology` |
| Sparse-clue investigation, geolocation | `osint-investigation` | `geo-sleuth`, `ctf-osint` |
| IOC enrichment, threat actors, campaigns | `threat-intelligence` | `threat-hunting` |
| Build detections from findings | `threat-hunting` | `malware-analysis` |

### Deliverables & QA
| Task | Primary |
|---|---|
| Pentest / RE / CTF report | `docs-generator` |
| Quality-gate a case package (evidence → finding → path) | `case-review` |
| Fix / route an unknown security skill | `reverse-skill-router` |

---

## 2. Toolchain discovery — resolve at runtime, never hardcode

Resolve binary paths at runtime via `Get-Command`, `PATH`, or environment variables (`$env:GHIDRA_INSTALL_DIR`, `$env:ANDROID_HOME` / `$env:ANDROID_SDK_ROOT`, or a configured tools root). Never hardcode user-specific drive letters or machine paths.

### Reverse engineering
| Tool | Discovery / Binary | Use |
|---|---|---|
| Ghidra | `$env:GHIDRA_INSTALL_DIR\ghidraRun.bat` | GUI decompiler |
| Ghidra headless | `$env:GHIDRA_INSTALL_DIR\support\analyzeHeadless.bat` | batch analysis / scripts |
| GhidraMCP | `ghidra-mcp` + Ghidra extension | MCP access, GUI or `--headless` |
| Cutter / Rizin | `cutter`, `rizin` on `PATH` | GUI + CLI RE |
| x64dbg | `x64dbg.exe` | Windows native debugging |
| dnSpy / ILSpy | `dnSpy.exe`, `dnSpy.Console.exe` | .NET decompile + CIL patch |
| Il2CppDumper | `Il2CppDumper.exe` | Unity IL2CPP symbols |
| JADX | `jadx`, `jadx-gui` | Android DEX → Java |
| Apktool | `apktool` | APK decode / rebuild |
| Frida | `frida` (Python CLI) | dynamic instrumentation |
| Detect It Easy | `diec`, `die` | packer / compiler / entropy |
| System Informer / Sysinternals | `SystemInformer.exe`, `procmon64.exe`, `procexp64.exe`, `strings64.exe` | process / handle / behaviour telemetry |
| CFF Explorer | `CFF Explorer.exe` | PE headers, ASLR/DEP flags |

### Network & web
| Tool | Discovery / Binary | Use |
|---|---|---|
| nmap | `nmap` on `PATH` | port/service scan |
| nuclei | `nuclei` on `PATH` | template-based vuln scan |
| Wireshark / tshark | `tshark`, `dumpcap` | capture + DPI |
| Burp Suite CE | `BurpSuiteCommunity.exe` | proxy, Repeater, Intruder |
| mitmproxy | `mitmproxy`, `mitmweb`, `mitmdump` | TLS intercept, scriptable |
| OWASP ZAP | `zap.bat` / `zap.sh` | automated web scan |
| sqlmap | `sqlmap` (if installed) | SQLi |
| Playwright | `npx playwright` | headless browser automation |

### Mobile / hardware / signals
| Tool | Discovery / Binary | Use |
|---|---|---|
| adb | `adb` (`$env:ANDROID_HOME\platform-tools\adb`) | Android device / wireless ADB |
| scrcpy | `scrcpy` | screen mirror + control |
| Perfetto | `perfetto` | CPU/GPU/jank traces |
| sigrok-cli / Zadig | `sigrok-cli`, `zadig.exe` | logic analyser, I2C/SPI/UART, WinUSB |

### Data & artefacts
| Tool | Discovery / Binary | Use |
|---|---|---|
| sqlite3 / sqldiff | `sqlite3` on `PATH` | DB forensics, schema diff |
| Wakaru | `wakaru` | JS bundle split, Vue SFC |
| wabt | `wasm2wat` | WASM → WAT |
| 7-Zip | `7z` | APK/IPA/ASAR/MSI/NSIS extraction |
| Everything | `es.exe` | instant Windows filesystem search |

### Engines
| MCP | Use |
|---|---|
| `rea` | primary autonomous RE engine (see §4) |
| `ghidra-mcp` | Ghidra program access over MCP |
| `artemis` | drive a connected Android device |
| `shodan` | internet-exposed host intel |
| `playwright` / `puppeteer` / `browse` | web target automation |

---

## 3. Standard workflows

### A. Black-box web assessment
1. `pentest-checklist` — scope + RoE, write `scope.md`.
2. `offensive-osint` + `hunt-subdomain` — attack surface.
3. `nmap` / `nuclei` for the exposed surface; `wireshark` if traffic matters.
4. `web-security-testing` + `burp-suite-testing` for manual depth.
5. Class-specific skills as findings appear (`hunt-sqli`, `hunt-idor`, …).
6. `docs-generator` for the report; `case-review` to gate evidence quality.

### B. Binary → vulnerability
1. `reverse-engineer-anything` (REA) or `ghidra-reverse` to understand the target.
2. `ghidra-mcp` for interactive function/string/xref queries once loaded.
3. `binary-analysis-patterns` for the analysis shape; `patch-diff-exploit` if a CVE/patch exists.
4. `pwn-chain` once you have a primitive.
5. `docs-generator`.

### C. Android app
1. `apk-reverse` — unpack, JADX, smali.
2. `android-pentesting-tricks` — manifest, exported components, WebView, pinning.
3. `frida-17` for runtime hooks; `artemis` or `adb`+`scrcpy` to observe on-device.
4. `sqlite-tools` on pulled databases; `mobile-reverse` for iOS parity.
5. `docs-generator`.

### D. CTF
1. `ctf-sandbox` to classify, then exactly one of `ctf-web` / `ctf-reverse` / `ctf-osint` / `pwn-chain`.
2. `case-review` before writing the write-up; `docs-generator` to produce it.

### E. Incident / malware
1. `digital-forensics` — preserve evidence first.
2. `malware-analysis` — static then dynamic, IOC extraction.
3. `threat-hunting` — turn IOCs into detections; `threat-intelligence` to enrich.

---

## 4. MCP discipline

- **`rea`** is the primary autonomous RE engine. Use `reverse-engineer-anything` as
  its skill. If REA cannot start or tools are missing, run `rea doctor` before anything
  else — it reports version/registration/skill drift.
- **`ghidra-mcp`** has two modes: GUI (extension loaded in a running Ghidra, default
  backend `http://127.0.0.1:8080/`) and `--headless --binary <path>` (in-process
  pyghidra). Headless needs `GHIDRA_INSTALL_DIR` and a supported Python runtime.
- **`blender-lab` / `blender`**: when both are registered, prefer `blender-lab` for `bpy` work.
- **`artemis`** is the sanctioned MCP bridge for driving a connected physical Android device.
- Prefer an MCP when it exists and is healthy; fall back to the CLI tools in §2 rather than inventing one.

---

## 5. Rules of engagement for this skill

1. **One primary skill.** Loading five skills for a narrow task wastes context; load a
   secondary only when the work actually crosses its boundary.
2. **Never invent a path or tool.** Everything usable is in §2. If it is not there,
   say so and offer the nearest alternative.
3. **Verify, do not assume.** A scan that "should" work is not a finding; run it and
   report real output. No finding without evidence.
4. **Authorisation is not optional.** See §0.
5. **Report defensively.** Findings go in a private report with reproduction steps and
   remediation, never into a public issue, screenshot or chat log.

---

## 6. Environment compatibility & integration notes

Check these compatibility constraints before spending cycles on unsupported setups:

| Item | Constraint | Path forward |
|---|---|---|
| `sqlmap`, `ffuf`, `amass`, `hydra`, `msfconsole`, `semgrep` | may not be installed by default | verify with `Get-Command`; install via `uv tool install` / `winget` / Go build (ask first) |
| Container-based MCPs (`MobSF`, `semgrep`, `mcp-zap-server`) | require a running Docker daemon | verify Docker is running before invoking; fall back to `zap.bat` + `burp-suite-testing` |
| HexStrike AI | reads/writes Kali paths, needs Linux + Docker | deploy on a Kali VM / WSL2 rather than Windows-native |
| Thin `nmap` / `nuclei` MCP wrappers | add nothing over the CLI | invoke the binary directly once verified on `PATH` |
| RF / Bluetooth routing | `bluetooth` skill may be absent | use `wifi-wireless` + `radio-sdr` for RF work |

### Reference lists worth reading (link only, nothing installed from them)
- `https://github.com/punkpeye/awesome-mcp-servers` — general MCP catalogue, Security section.
- `https://github.com/R00T-Kim/awesome-offensive-mcp` — small (29★) but on-topic offensive MCP list.
- `https://github.com/crowdere/Awesome-RE-MCP` — RE MCP list (last pushed 2025-07).
- `https://github.com/JoasASantos/awesome-cybersecurity-MCP` — actively updated security MCP list.
- `https://github.com/enaqx/awesome-pentest` — 28k★ classic pentest reading list.

---

## 7. Quick invocation cheat sheet

```
Web app        → web-security-testing (+ burp-suite-testing)
Single bug cl. → hunt-<class>   (sqli, xss, idor, ssrf, xxe, oauth, …)
Binary         → reverse-engineer-anything → ghidra-reverse → ghidra-mcp
Android        → apk-reverse → android-pentesting-tricks → frida-17 → artemis
AD / Entra     → windows-ad / m365-entra-attack
Cloud/K8s      → kubernetes-pentesting / cloud-k8s
CTF            → ctf-sandbox → ctf-web | ctf-reverse | ctf-osint | pwn-chain
Report         → docs-generator (+ case-review gate)
Lost           → reverse-skill-router
```
