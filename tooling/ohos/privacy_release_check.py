#!/usr/bin/env python3
"""DSHOS push / release privacy gate.

Run from the repository root BEFORE every `git push` and before uploading any
release asset:

    python tooling/ohos/privacy_release_check.py
    python tooling/ohos/privacy_release_check.py --include-ignored

It scans every file in the working tree (except .git) and reports ONLY the
category, location and a redacted preview — never the full secret value.

Exit code 1 means a hard failure: credential/key files, real-looking tokens or
private keys outside tests, signing secrets, or personal machine paths / LAN IPs
in docs or user-facing files. Test fixtures that are clearly fake are listed as
warnings; review them manually and never add real credentials to a test.
"""
from __future__ import annotations

import argparse
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

DENY_EXT = {
    ".p12", ".pfx", ".jks", ".keystore", ".pem", ".key", ".cer", ".crt",
    ".p7b", ".p7c", ".mobileprovision", ".provisionprofile", ".env", ".kdbx",
    ".hap", ".apk", ".aab",
}
DENY_NAMES = {"id_rsa", "id_dsa", "id_ecdsa", "id_ed25519", "credentials.json", ".netrc", ".npmrc", ".pypirc"}
SKIP_DIRS = {".git", "node_modules", ".dart_tool", ".hvigor", "build", "oh_modules"}

# category -> (severity, regex, flags)
PATTERNS = {
    "private_key_block": ("high", r"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----", 0),
    "github_token": ("high", r"\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{30,}\b", 0),
    "github_pat": ("high", r"\bgithub_pat_[A-Za-z0-9_]{40,}\b", 0),
    "openai_like_key": ("high", r"\bsk-(?:proj-|svcacct-|admin-)?[A-Za-z0-9_-]{24,}\b", 0),
    "aws_access_key": ("high", r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b", 0),
    "google_api_key": ("high", r"\bAIza[0-9A-Za-z_\-]{30,}\b", 0),
    "slack_token": ("high", r"\bxox[baprs]-[A-Za-z0-9\-]{10,}\b", 0),
    "jwt": ("medium", r"\beyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\b", 0),
    "url_with_password": ("high", r"https?://[^\s/:@'\"`]+:[^\s/@'\"`]+@[^\s/'\"`]+", 0),
    "signing_secret_literal": ("high", r"(?i)\b(?:keyPwd|keystorePwd|storePassword|keyPassword|keystorePassword)\b\s*[:=]\s*['\"]?([^\s'\"$,;}]{3,})", 0),
    "secret_assignment": ("medium", r"(?i)\b(password|passwd|passphrase|api[_-]?key|apikey|secret[_-]?key|access[_-]?token|auth[_-]?token|refresh[_-]?token|client[_-]?secret|private[_-]?key)\b\s*[:=]\s*['\"`]([^'\"`\s]{6,})['\"`]", 0),
}

LOCAL_PATH_PATTERNS = [
    ("local_machine_path", "high", r"(?i)[A-Z]:\\(?:deepseck|wwork|OpenMotion|sign|Users\\Administrator|RJ\\DevEco)[^\s`\"'）)]*", 0),
    ("windows_user_path", "high", r"(?i)[A-Z]:\\Users\\(?!<|…|me\b|user\b|username\b)[A-Za-z0-9_.-]+", 0),
    ("mac_user_path", "high", r"/Users/(?!<|…|me\b|user\b|username\b|shared\b|Guest\b)[A-Za-z0-9_.-]+/", 0),
]
LAN_IP = re.compile(r"\b192\.168\.\d{1,3}\.\d{1,3}\b")
# Files where 192.168.1.20 is an intentional UI example, not a real device.
LAN_IP_EXAMPLE_FILES = (
    "app/lib/l10n/", "app/lib/ui/session/exec_host_sheet.dart", "app/lib/desktop/ui/devices_page.dart",
)
DOC_PATH_RE = re.compile(r"(?i)(^|/)(README[^/]*\.md|docs/|design/|AGENTS\.md|SECURITY\.md|RELEASE[^/]*\.(md|txt))")
TEST_PATH_RE = re.compile(r"(?i)(^|/)(test|tests|fixtures|__tests__|integration_test)(/|$)|\.(test|spec)\.[a-z0-9]+$|/test_[^/]+\.py$|/agent-host-[^/]*\.test\.mjs$|(^|/)test-host\.sh$|/tests?[-_][^/]+\.(sh|py|mjs|js|dart)$")


def redact(s: str) -> str:
    s = s.strip()
    return "***" if len(s) <= 8 else s[:3] + "…" + s[-2:]


def is_testish(rel: str) -> bool:
    return bool(TEST_PATH_RE.search(rel))


def scan(root: Path, include_ignored: bool):
    hard: list[tuple[str, str, str]] = []
    warn: list[tuple[str, str, str]] = []
    files = []
    for p in root.rglob("*"):
        if not p.is_file():
            continue
        rel = p.relative_to(root).as_posix()
        if any(part in SKIP_DIRS for part in p.parts) or rel.startswith(".git/"):
            continue
        if not include_ignored:
            # respect .gitignore using git check-ignore batch
            pass
        files.append((p, rel))
    ignored = set()
    if not include_ignored:
        try:
            out = subprocess.run(["git", "-C", str(root), "ls-files", "--others", "--ignored", "--exclude-standard", "-z"],
                                 capture_output=True, timeout=60)
            ignored = {x.decode("utf-8", "replace") for x in out.stdout.split(b"\0") if x}
        except Exception:
            pass
    for p, rel in files:
        if rel in ignored:
            continue
        ext = p.suffix.lower()
        testish = is_testish(rel)
        if (ext in DENY_EXT or p.name in DENY_NAMES) and not testish:
            hard.append(("credential_or_package_file", rel, "forbidden extension/name in repository"))
            continue
        try:
            if p.stat().st_size > 4_000_000:
                continue
            data = p.read_bytes()
        except OSError:
            continue
        text = data.decode("utf-8", "ignore")
        for cat, (sev, pat, flags) in PATTERNS.items():
            for m in re.finditer(pat, text, flags):
                if cat in ("secret_assignment", "signing_secret_literal"):
                    grp = m.group(m.lastindex) if m.lastindex else m.group(0)
                    if re.search(r"(?i)(placeholder|example|dummy|fake|mock|test|sample|your[_-]|changeme|redacted|process\.env|System\.getenv|getenv\(|\$\{|\$\(|settings\.|_key\b|===|!==|null|none|undefined|true|false)", grp) or re.search(r"(?i)(placeholder|example|dummy|fake|mock|sample|your[_-]|changeme|redacted|not-a-real|super-secret|fixture)", m.group(0)):
                        continue
                if cat == "jwt":
                    continue
                if cat == "url_with_password" and ("${" in m.group(0) or "settings." in m.group(0)):
                    # Runtime-built proxy URL from the user's own configured settings, not a literal credential.
                    continue
                context_line = text[text.rfind("\n", 0, m.start()) + 1: text.find("\n", m.start()) if text.find("\n", m.start()) >= 0 else len(text)]
                if cat == "private_key_block" and re.search(r"(?i)(hintText|placeholder|example|输入|示例|粘贴|…|\\.\\.\\.)", context_line):
                    # UI hint text that merely shows a PEM header, not key material.
                    warn.append((cat, f"{rel}:{text.count(chr(10), 0, m.start()) + 1}", redact(m.group(0))))
                    continue
                ln = text.count("\n", 0, m.start()) + 1
                item = (cat, f"{rel}:{ln}", redact(m.group(0)))
                if testish or sev == "medium":
                    warn.append(item)
                else:
                    hard.append(item)
        # Personal machine paths: hard fail in docs/README/user-facing files, warning elsewhere.
        for cat, sev, pat, flags in LOCAL_PATH_PATTERNS:
            for m in re.finditer(pat, text, flags):
                ln = text.count("\n", 0, m.start()) + 1
                item = (cat, f"{rel}:{ln}", redact(m.group(0)))
                (hard if DOC_PATH_RE.search(rel) or not testish else warn).append(item)
        # Real LAN IPs in docs / release notes are not acceptable.
        if DOC_PATH_RE.search(rel) and not rel.startswith("design/renders/"):
            for m in LAN_IP.finditer(text):
                ln = text.count("\n", 0, m.start()) + 1
                hard.append(("private_lan_ip_in_docs", f"{rel}:{ln}", m.group(0)))
        if not testish and not rel.startswith(LAN_IP_EXAMPLE_FILES):
            for m in LAN_IP.finditer(text):
                # code constants / examples are warnings; docs are handled above
                ln = text.count("\n", 0, m.start()) + 1
                if ext in (".md", ".txt", ".rst", ".html"):
                    if not DOC_PATH_RE.search(rel):
                        warn.append(("private_lan_ip_in_text", f"{rel}:{ln}", m.group(0)))
    return hard, warn, len(files)


def main() -> int:
    ap = argparse.ArgumentParser(description="DSHOS privacy gate for push / release")
    ap.add_argument("--include-ignored", action="store_true", help="also scan ignored files (build outputs, local signing material)")
    ap.add_argument("--root", default=str(ROOT))
    args = ap.parse_args()
    root = Path(args.root).resolve()
    hard, warn, nfiles = scan(root, args.include_ignored)
    print(f"privacy gate: {root}")
    print(f"scanned {nfiles} files; hard failures: {len(hard)}; review warnings: {len(warn)}")
    if hard:
        print("\nHARD FAILURES (must fix before push / release):")
        for cat, loc, val in hard[:80]:
            print(f"  [{cat}] {loc}  {val}")
        if len(hard) > 80:
            print(f"  ... and {len(hard) - 80} more")
    if warn:
        print("\nWARNINGS (upstream test fixtures / examples — review, do not add real secrets):")
        by = Counter((c, loc.rsplit(':', 1)[0]) for c, loc, _ in warn)
        for (cat, loc), n in by.most_common(40):
            print(f"  [{cat}] {loc} ×{n}")
    if hard:
        print("\nRESULT: BLOCKED. Do not push or upload until every hard failure is resolved and this script exits 0.")
        return 1
    print("\nRESULT: PASS (no hard failures). Also review `git diff --cached` and GitHub secret-scanning alerts before pushing.")
    return 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
