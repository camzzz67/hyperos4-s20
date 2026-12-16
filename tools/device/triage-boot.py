#!/usr/bin/env python3
"""Read-only HyperOS 4 S20 boot-log triage (stdlib only).
Usage: python3 tools/device/triage-boot.py <folder> [--json]
See docs/BOOT-LOG-KIT.md; TWRP logs are context only.
"""
import argparse, gzip, json, re, sys, zlib
from pathlib import Path

P = ["system", "system_ext", "product", "vendor", "odm", "mi_ext", "metadata", "data"]
LOG = P[:6]
T = {"/system": "system", "/system_ext": "system_ext", "/product": "product",
     "/vendor": "vendor", "/odm": "odm", "/mnt/vendor/mi_ext": "mi_ext",
     "/metadata": "metadata", "/data": "data"}
C = {
 1: "Bootloader/AVB rejects footerless boot (vbmeta flags not 3)",
 2: "First-stage dm-linear/EROFS/logical mount or root switch fails",
 3: "Second-stage init/SELinux policy/property area fails",
 4: "Framework/vendor ABI or early service crash",
 5: "/data metadata encryption or /metadata first-boot failure",
 6: "Kernel/Android 17 syscall, BPF loader or driver gap",
 7: "Slot-suffix/A-B activation (_a/_b names searched)",
 8: "Hardware/firmware bring-up or watchdog/boot loop",
 9: "Flash/install mismatch or bad readback",
}
A = {
 1: "Read-only `od -An -tx1 -j120 -N4 /dev/block/by-name/vbmeta`: expected `00 00 00 03`; if not, fix vbmeta flags 3 before flash; if 3, capture missing logs.",
 2: "Capture pstore; check flashed super against images.sha256 and installer logs; if mismatch, reinstall only v2 China zip; no image change without proof.",
 3: "Capture pstore/logcat; fix property/type mapping or vendor_init rules and recheck enforcing; do not leave permissive.",
 4: "Capture logcat/pstore; check VNDK30 libs, media_profiles_vendor.xml, audio/HAL and vendor modules; fix in vendor/system.",
 5: "Capture pstore; Format Data in TWRP (erases /data) with charger if first-boot encryption failed; check /metadata ext4 and keymaster/TEEGRIS/keystore2 order.",
 6: "Capture tombstone/dmesg; if ENOSYS epoll_pwait2 or oops proven, fix kernel and rebuild; syscall 441/caps 38-40 exist.",
 7: "Keep slotselect, SLOT_SUFFIXED, /hyos990.ab and hyos.ab=1 out; confirm no non-empty androidboot.slot_suffix at runtime.",
 8: "Capture pstore; check /vendor/firmware, built-in probes and watchdog reason; rebuild kernel only on proof.",
 9: "Stop; verify SHA-256 of zip/images and readback; reinstall v2 China zip only if mismatch is measured.",
}
NBA = "Known blocker: Android 17 Tethering netbpfload rejects Linux < 5.4 (`Android 25Q2 requires kernel 5.4.`), exits 6 and triggers `reboot_on_failure reboot,bpfloader-failed` before zygote; patch/rebuild com.android.tethering or kernel and re-sign before next phone test; do not flash this zip unchanged."
ERR = re.compile(r"(?i)(error|fail|fatal|denied|crash|died|exited|timeout|unable|could not|abort|not found|refused|can't|cannot)")

def read_text(p):
    try: d = p.read_bytes()
    except OSError: return None
    n = p.name.lower()
    try:
        if n.endswith(".enc.z"): d = zlib.decompressobj(-15).decompress(d)
        elif n.endswith(".gz"): d = gzip.decompress(d)
    except Exception: pass
    return d.decode("utf-8", "replace")

def classify(rel):
    low, n = rel.lower(), Path(rel.lower()).name
    if n.endswith(".absent"): return "absent"
    if n == "empty.txt": return "marker"
    if n == "pstore-list.txt": return "context"
    parts = low.split("/")
    if "pstore" in parts or n.startswith("last_kmsg") or n.startswith("dmesg") or n.startswith("kernel") or "console-ramoops" in n: return "boot"
    if n.startswith("twrp-dmesg") or n in ("recovery.log", "proc-mounts.txt"): return "context"
    if n.startswith("logcat"): return "logcat"
    if re.search(r"(^|/)(proc-)?cmdline(\.txt)?$", low): return "cmdline"
    if n in ("getprop.txt", "props-key.txt"): return "props"
    if n == "state.txt": return "state"
    if re.search(r"(update-binary|install-logical|installer|check-super|updater)", n): return "installer"
    return "context"

def load(root):
    cats = {k: [] for k in ("boot", "logcat", "cmdline", "props", "state", "installer", "context", "absent", "marker")}
    for p in sorted(root.rglob("*")):
        if not p.is_file(): continue
        rel = p.relative_to(root).as_posix(); k = classify(rel); t = "" if k == "absent" else (read_text(p) or "")
        if k in ("boot", "logcat") and not t.strip(): continue
        if k == "boot" and (t.strip().startswith("no files in /sys/fs/pstore") or "no /proc/last_kmsg" in t[:80]):
            cats["marker"].append((rel, t.strip())); continue
        cats[k].append((rel, t))
    return cats

def parse_props(cats):
    props = {}
    for _, t in cats["props"]:
        for raw in t.splitlines():
            line = raw.strip()
            m = re.match(r"^\[([^\]]+)\]:\s*\[(.*)\]$", line) or re.match(r"^([A-Za-z0-9_.-]+)\s*=\s*(.*)$", line)
            if m: props[m.group(1).strip()] = m.group(2).strip()
    return props

def parse_vbmeta(cats):
    lines = "\n".join(t for _, t in cats["state"]).splitlines()
    pat = re.compile(r"^\s*([0-9a-fA-F]{2}(?:\s+[0-9a-fA-F]{2}){3})\s*$")
    cands = []
    for i, line in enumerate(lines):
        m = pat.match(line)
        if m:
            near = any("vbmeta" in x.lower() for x in lines[max(0, i - 3):i + 1])
            cands.append((near, i, m.group(1).lower().replace(" ", "")))
    for near, _, val in sorted(cands, key=lambda x: (not x[0], x[1])):
        if near: return val
    return cands[0][2] if cands else None

def cmdparam(cl, key):
    if cl is None: return None
    m = re.search(r"(?:^|\s)" + re.escape(key) + r"=([^\s]*)", cl)
    return m.group(1) if m else None

def triage(root):
    cats = load(root)
    boot = [(r, l.strip()) for r, t in cats["boot"] for l in t.splitlines() if l.strip()]
    log = [(r, l.strip()) for r, t in cats["logcat"] for l in t.splitlines() if l.strip()]
    user = boot + log
    inst = [(r, l.strip()) for r, t in cats["installer"] for l in t.splitlines() if l.strip()]
    bcls, ccls = [], []
    for r, t in cats["boot"]:
        for l in t.splitlines():
            m = re.search(r"(?:Kernel command line|Command line):\s*(.*)$", l)
            if m and m.group(1).strip(): bcls.append((r, m.group(1).strip()))
    for r, t in cats["cmdline"]:
        first = next((x.strip() for x in t.splitlines() if x.strip()), "")
        if first: ccls.append((r, first))
    bcl = bcls[-1][1] if bcls else None
    ccl = ccls[0][1] if ccls else None
    props = parse_props(cats)
    pcap = bool(cats["props"])
    ctx_rec = props.get("ro.twrp.boot") == "1" or props.get("ro.boot.mode", "").lower() == "recovery" or "twrp" in props.get("ro.build.fingerprint", "").lower()
    if ctx_rec: ctx = "recovery/TWRP (getprop and /proc/cmdline describe TWRP, not the failed HyperOS boot)"
    elif props.get("sys.boot_completed") == "1" or cats["logcat"]: ctx = "Android userspace capture"
    else: ctx = "unknown/recovery"
    bslot, cslot, pslot = cmdparam(bcl, "androidboot.slot_suffix"), cmdparam(ccl, "androidboot.slot_suffix"), props.get("ro.boot.slot_suffix")
    obs = []
    for _, l in user:
        for m in re.finditer(r"(?<![A-Za-z0-9_])(system|system_ext|product|vendor|odm|mi_ext|metadata|userdata)_([ab])(?![A-Za-z0-9_])", l):
            if m.group(0) not in obs: obs.append(m.group(0))
    ss = []
    if bslot is not None: ss.append(("boot_cmdline", bslot))
    if cslot is not None: ss.append(("captured_cmdline", cslot))
    if pslot is not None: ss.append(("ro.boot.slot_suffix", pslot))
    nonempty = [x for x in ss if x[1] != ""]; empty = [x for x in ss if x[1] == ""]
    sstat = "PRESENT" if (nonempty or obs) else ("PRESENT-BUT-EMPTY" if empty else "ABSENT")
    sval = nonempty[0][1] if nonempty else (empty[0][1] if empty else None)

    ev = {p: [] for p in P}
    dm_fail, root_fail, fst_fail = [], [], []
    for r, l in boot:
        if "Unable to move mount at" in l: root_fail.append((r, l))
        if "Failed to mount required partitions early" in l: fst_fail.append((r, l))
        if re.search(r"(?i)(Could not read logical partition metadata|Could not locate logical partition tables|Could not create logical partition|Could not map partition|device '[^']+' not found after polling timeout)", l): dm_fail.append((r, l))
        m = re.search(r"__mount\([^)]*target=([^,)\s]+)[^)]*type=([^,)\s]+)[^)]*\)=(-?\d+):\s*(.*)$", l)
        if m:
            part = T.get(m.group(1).rstrip(":.,") or "") or T.get(m.group(1).rstrip("/"))
            if part: ev[part].append((int(m.group(3)) == 0, m.group(2), l))
            continue
        m = re.search(r"(?i)\b(?:Mounted|Successfully mounted)\s+(/[A-Za-z0-9_./-]+)", l)
        if m:
            part = T.get(m.group(1).rstrip(":.,"))
            if part: ev[part].append((True, "?", l))
            continue
        m = re.search(r"(?i)(?:Failed to mount|Could not mount)\s+(/[A-Za-z0-9_./-]+)", l)
        if m:
            part = T.get(m.group(1).rstrip(":.,"))
            if part: ev[part].append((False, "?", l))
    parts = {}
    for p in P:
        es = ev[p]
        if not es:
            note = "no per-partition line; first stage reported required-partition failure" if fst_fail else "no mount line for this partition"
            parts[p] = {"status": "unknown", "type": None, "note": note, "evidence": []}
            continue
        last = es[-1]; st = "mounted" if last[0] else "failed"; note = ""
        if st == "mounted" and any(not e[0] for e in es[:-1]): note = "fallback row succeeded after earlier failed row"
        if st == "failed" and any(e[0] for e in es[:-1]): note = "mounted earlier then later attempt failed"
        parts[p] = {"status": st, "type": None if last[1] == "?" else last[1], "note": note, "evidence": [e[2] for e in es[-2:]]}

    avc = []
    for r, l in user:
        if re.search(r"\bavc:\s+denied\b", l):
            v = f"{r}: {l}"
            if v not in avc: avc.append(v)
    crypto = []
    for r, l in user:
        if re.search(r"(?i)(keymaster|teegris|keystore2|keymint|km_compat|tzdev|tzirs)", l) and ERR.search(l):
            v = f"{r}: {l}"
            if v not in crypto: crypto.append(v)
    enosys, enosys_err = [], False
    for r, l in user:
        if re.search(r"(?i)epoll_pwait2|\bENOSYS\b|Function not implemented|syscall\s*441", l):
            v = f"{r}: {l}"
            if v not in enosys: enosys.append(v)
            low = l.lower()
            if ("epoll_pwait2" in low and any(k in low for k in ("enosys", "not implemented", "error", "fail"))) or (re.search(r"(?i)\bENOSYS\b|Function not implemented", l) and re.search(r"(?i)epoll|libutils|libc|fatal|failed|error", l)):
                enosys_err = True
    oops, init_panic, koops, panics = [], False, False, []
    for r, l in boot:
        if re.search(r"(?i)Kernel panic|Attempted to kill init|Oops\s*:|Internal error:\s*Oops|Unable to handle kernel|BUG: unable to handle|watchdog.*(bite|timeout|reset)|soft lockup|hard lockup", l):
            oops.append(f"{r}: {l}"); panics.append(f"{r}: {l}")
            if re.search(r"(?i)Attempted to kill init", l): init_panic = True
            if re.search(r"(?i)Oops\s*:|Internal error:\s*Oops|Unable to handle kernel|BUG: unable to handle", l): koops = True
    for r, l in log:
        if re.search(r"(?i)Fatal signal|FATAL EXCEPTION|SIGSEGV|SIGABRT|Kernel panic|Oops\s*:", l):
            v = f"{r}: {l}"
            if v not in oops: oops.append(v)
    bootc = props.get("sys.boot_completed")
    vb = parse_vbmeta(cats)
    ierr = []
    for r, l in inst:
        bad = (re.search(r"(?i)(sha-?256|readback|digest|hash).*(mismatch|differ|wrong|failed|invalid)", l) or
               re.search(r"(?i)(mismatch|differ).*(sha|readback|digest|hash)", l) or
               re.search(r"\bREFUSED\b", l) or
               (re.search(r"(?i)(installer|install|update-binary).*(exit|status|failed|refused|code)", l) and re.search(r"(?i)(failed|refused|mismatch|error|[1-9][0-9]?\b)", l)) or
               re.search(r"(?i)(failed to write|write failed|short write|incomplete write|install failed|install refused|error:.*(super|boot|dtbo|readback|mismatch))", l))
        if bad:
            v = f"{r}: {l}"
            if v not in ierr: ierr.append(v)
    bpf, bpf_ver = [], False
    for r, l in user:
        if (re.search(r"(?i)(netbpfload|bpfloader|bpf\.progs_loaded|hyper_bpfloader|reboot,.*bpfloader)", l) and
            re.search(r"(?i)(requires kernel|exited|failed|failure|error|hang|reboot_on_failure|progs_loaded|DO NOT EXPECT|CRITICAL|kver|skipping|unsupported)", l)) or re.search(r"(?i)(NetBpfLoad|Android 25Q2 requires kernel 5\.4|Android 25Q4 requires kernel 5\.10|Android 26Q4 requires kernel 5\.15)", l):
            v = f"{r}: {l}"
            if v not in bpf: bpf.append(v)
            if re.search(r"(?i)(requires kernel|CRITICAL FAILURE|DO NOT EXPECT|Unsupported kernel)", l): bpf_ver = True

    facts = {
        "capture_context": ctx,
        "evidence": {"pstore_boot_logs": [r for r, _ in cats["boot"]], "last_kmsg": any("last_kmsg" in r.lower() for r, _ in cats["boot"]),
                     "logcat": [r for r, _ in cats["logcat"]], "installer_logs": [r for r, _ in cats["installer"]],
                     "props_captured": pcap, "state_captured": bool(cats["state"]), "twrp_context_files": [r for r, _ in cats["context"]]},
        "boot_cmdline": bcl, "captured_cmdline": ccl,
        "slot_suffix": {"status": sstat, "value": sval, "present": bool(ss or obs), "boot_cmdline_param": bslot,
                        "captured_cmdline_param": cslot, "prop": pslot, "observed_suffixed_names": obs},
        "partitions": parts, "root_switch_failed": bool(root_fail), "root_switch_fail_lines": [f"{r}: {l}" for r, l in root_fail],
        "first_stage_failed": bool(fst_fail), "first_stage_fail_lines": [f"{r}: {l}" for r, l in fst_fail],
        "dm_failures": [f"{r}: {l}" for r, l in dm_fail],
        "avc_lines": avc, "crypto_errors": crypto, "enosys_epoll_lines": enosys, "enosys_error": enosys_err,
        "oops_panic_lines": oops, "init_exit_panic": init_panic, "kernel_oops": koops,
        "netbpfload_lines": bpf, "netbpfload_version_block": bpf_ver,
        "sys_boot_completed": bootc, "vbmeta_flags": vb,
        "vbmeta_flags_ok": (vb == "00000003") if vb is not None else None,
        "installer_errors": ierr, "installer_failed": bool(ierr),
    }

    sc = {i: 0 for i in C}; cev = {i: [] for i in C}
    def add(cid, w, txt):
        if w > 0:
            sc[cid] += w
            if txt and txt not in cev[cid]: cev[cid].append(txt)

    if vb is not None and vb != "00000003":
        add(1, 10, f"vbmeta flags = {vb} (expected 00000003); bootloader can refuse the footerless boot before init")
    if not boot and not log and vb is None:
        add(1, 2, "No kernel/logcat trace and vbmeta flags not captured")
    flog = [p for p in LOG if parts[p]["status"] == "failed"]
    for i, p in enumerate(flog):
        add(2, 4 if i == 0 else 1, f"partition {p} mount failed: {parts[p]['evidence'][-1:]}")
    if dm_fail: add(2, 4, f"dm-linear/logical failure: {dm_fail[-1][1]}")
    if fst_fail: add(2, 3, f"required partitions early failure: {fst_fail[-1][1]}")
    if root_fail: add(2, 5, f"first-stage root switch failed: {root_fail[-1][1]}")
    if init_panic and (flog or dm_fail or fst_fail or root_fail):
        add(2, 2, "kernel panic after init exit (Attempted to kill init) following first-stage failure")
    for _, l in boot:
        if re.search(r"(?i)Failed to initialize property area", l): add(3, 7, f"property area failure: {l}")
        if re.search(r"(?i)InitFatalReboot", l): add(3, 4, f"InitFatalReboot: {l}")
        if re.search(r"(?i)(Unable to open SELinux policy|Failed to load SELinux policy|SELinux.*(failed|error)|could not load.*policy|policy.*load failed|sepolicy.*failed)", l):
            add(3, 5, f"SELinux policy failure: {l}")
    if avc: add(3, 1, f"{len(avc)} AVC denial line(s); first: {avc[0]}")
    for _, l in user:
        if re.search(r"(?i)Service 'zygote'.*(exited|died|failed|crash)|zygote.*(exited|died|crash)", l): add(4, 5, f"zygote crash/exit: {l}")
        if re.search(r"(?i)media_profiles_vendor\.xml.*(failed|error)|CHECK\(.*fopen\(xml|fopen\(xml.*failed", l): add(4, 4, f"media_profiles_vendor.xml failure: {l}")
        if re.search(r"(?i)cannot locate symbol|dlopen failed", l): add(4, 4, f"linker/ABI failure: {l}")
        if re.search(r"(?i)Could not register Audio Core API", l): add(4, 3, f"audio/HAL failure: {l}")
        if re.search(r"(?i)ffs_do_functionfs_bind", l): add(4, 2, f"USB functionfs failure: {l}")
        if re.search(r"(?i)Service '[^']+'\s+exited with status", l) and "bpfloader" not in l.lower(): add(4, 1, f"early service exit: {l}")
    for _, l in log:
        if re.search(r"(?i)Fatal signal|FATAL EXCEPTION|SIGSEGV|SIGABRT", l): add(4, 2, f"userspace crash: {l}")
    if parts["metadata"]["status"] == "failed": add(5, 4, f"/metadata mount failed: {parts['metadata']['evidence'][-1:]}")
    if parts["data"]["status"] == "failed": add(5, 5, f"/data mount failed: {parts['data']['evidence'][-1:]}")
    if crypto: add(5, 3, f"keymaster/TEEGRIS/keystore2 error(s): {len(crypto)}; first: {crypto[0]}")
    for _, l in user:
        if re.search(r"(?i)(metadata_encryption|dm-default-key|encryptFstab|Failed to encrypt|/metadata/vold|metadata encryption)", l) and ERR.search(l):
            add(5, 3, f"metadata encryption error: {l}")
        if re.search(r"(?i)vold", l) and re.search(r"(?i)(fail|error|unable|could not|timeout)", l) and re.search(r"(?i)(data|metadata|key|crypt|mount)", l):
            add(5, 2, f"vold error: {l}")
    if enosys_err: add(6, 7, f"ENOSYS/epoll_pwait2 runtime failure: {enosys[0]}")
    elif enosys: add(6, 1, f"epoll_pwait2 mention without error: {enosys[0]}")
    for _, l in user:
        if re.search(r"(?i)Unknown symbol|module.*(failed|error)", l): add(6, 3, f"kernel/module symbol error: {l}")
    if koops: add(6, 4, f"kernel oops/panic: {panics[0] if panics else 'see oops_panic_lines'}")
    elif panics and not init_panic: add(6, 2, f"kernel panic without init-exit signature: {panics[0]}")
    if bpf_ver or any(re.search(r"(?i)(bpfloader-failed|wait_for_prop bpf\.progs_loaded|NetBpfLoad.*requires kernel|Service 'bpfloader')", l) for _, l in user):
        add(6, 8, "NetBpfLoad/bpfloader version or startup failure: " + (bpf[0] if bpf else "see netbpfload_lines"))
    if bslot not in (None, ""): add(7, 4, f"boot cmdline androidboot.slot_suffix={bslot}")
    if pslot not in (None, ""): add(7, 4, f"ro.boot.slot_suffix={pslot}")
    if cslot not in (None, "") and not ctx_rec: add(7, 2, f"captured cmdline androidboot.slot_suffix={cslot}")
    if obs: add(7, 4, "observed suffixed names: " + ", ".join(obs[:5]))
    for _, l in user:
        if re.search(r"(?i)device '(system|system_ext|product|vendor|odm|mi_ext)_[ab]' not found", l): add(7, 4, f"suffixed device failure: {l}")
        if re.search(r"(?i)hyos_ab.*booting slot|SLOT_SUFFIXED|Error updating for slotselect", l): add(7, 3, f"slotselect/hyos_ab sign: {l}")
    if sstat == "PRESENT" and flog and any("No such file or directory" in x for p in flog for x in parts[p]["evidence"]):
        add(7, 3, "logical mount failed with ENOENT while slot suffix present")
    hw_re = re.compile(r"(?i)(probe.*(fail|timed?\s*out)|request_firmware.*(fail|error)|firmware.*(fail|error|not found)|(ufs|panel|dsi|decon|touch|sec_ts|usb|charger|modem|wifi).*(error|fail|timeout)|watchdog.*(bite|timeout|reset)|soft lockup|hard lockup|reset.*timeout)")
    hw = [f"{r}: {l}" for r, l in boot if hw_re.search(l)]
    if hw:
        add(8, 4, f"hardware/firmware/watchdog sign: {hw[0]}")
        if len(hw) > 1: add(8, 2, f"additional hardware/firmware/watchdog signs: {len(hw) - 1}")
        for x in hw[1:3]: add(8, 1, f"hardware line: {x}")
    if bootc != "1": add(8, 2, "sys.boot_completed is not 1 / not captured" if bootc is None else f"sys.boot_completed={bootc}")
    if ierr:
        add(9, 8, f"installer/readback error(s): {len(ierr)}; first: {ierr[0]}")
        if any(re.search(r"(?i)mismatch|differ|refused|readback", x) for x in ierr): add(9, 2, "installer reports mismatch/refused/readback failure")

    matches = []
    for cid in C:
        if sc[cid] <= 0: continue
        cert = "high" if sc[cid] >= 7 else ("medium" if sc[cid] >= 4 else "low")
        act = NBA if (cid == 6 and bpf_ver) else A[cid]
        matches.append({"id": cid, "title": C[cid], "certainty": cert, "score": sc[cid], "evidence": cev[cid], "action": act})
    matches.sort(key=lambda x: (-x["score"], x["id"]))
    if bootc == "1":
        primary, status = None, "boot_completed"
        nxt = "sys.boot_completed=1: Android reports boot complete. Verify hardware/radio functions and keep logs; first-boot failure list not selected."
    elif matches and matches[0]["score"] >= 4:
        primary, status, nxt = matches[0], "probable_cause", matches[0]["action"]
    else:
        primary, status = None, "undetermined"
        if not boot and not log:
            nxt = ("No boot trace or vbmeta flags captured. Capture /sys/fs/pstore first, installer logs and read-only vbmeta flags; do not change images."
                   if vb is None else "No boot trace captured. Capture /sys/fs/pstore first, last_kmsg, installer logs and logcat; do not change images.")
        else:
            nxt = "No ordered-list cause is strongly supported. Capture full pstore, last_kmsg, logcat and installer logs; do not change images."
    return {"input": str(root), "status": status, "facts": facts, "primary_cause": primary, "matches": matches, "next_action": nxt}

def show(res):
    f = res["facts"]; e = f["evidence"]; sl = f["slot_suffix"]
    print(f"Boot log triage — {res['input']}\nCapture context: {f['capture_context']}")
    print(f"Evidence: pstore={len(e['pstore_boot_logs'])} last_kmsg={int(e['last_kmsg'])} logcat={len(e['logcat'])} installer={len(e['installer_logs'])} props={int(e['props_captured'])} state={int(e['state_captured'])}")
    print("\n== (a) FACTS READ ==")
    print("Failed-boot cmdline: " + (f["boot_cmdline"] or "NOT FOUND in pstore/last_kmsg"))
    print("Captured /proc/cmdline: " + ((f["captured_cmdline"] or "not captured") + (" (current kernel, not failed boot)" if f["captured_cmdline"] else "")))
    print(f"slot_suffix: {sl['status']} (value={sl['value']!r}; present={sl['present']}); boot={sl['boot_cmdline_param']!r} captured={sl['captured_cmdline_param']!r} prop={sl['prop']!r} observed={sl['observed_suffixed_names'] or 'none'}")
    print("Partitions:")
    for p in P:
        it = f["partitions"][p]; typ = f" ({it['type']})" if it.get("type") else ""
        note = f" [{it['note']}]" if it.get("note") and it["status"] != "unknown" else ""
        print(f"  {p:<12} {it['status']}{typ}{note}")
        for l in it.get("evidence", [])[-2:]: print("      " + l)
    for flag, label, key in (("root_switch_failed", "First-stage root switch: FAILED", "root_switch_fail_lines"), ("first_stage_failed", "First-stage required partitions: FAILED", "first_stage_fail_lines"), ("dm_failures", "dm-linear/logical errors", "dm_failures")):
        if f[flag]: print(label + ": " + (f[key][-1] if isinstance(f[key], list) else f[key]))
    for label, key in (("AVC denials", "avc_lines"), ("Keymaster/TEEGRIS/keystore2 errors", "crypto_errors"), ("ENOSYS/epoll_pwait2 lines", "enosys_epoll_lines"), ("Oops/panic lines", "oops_panic_lines"), ("NetBpfLoad/bpfloader errors", "netbpfload_lines")):
        xs = f[key]; extra = {"enosys_epoll_lines": f" (error={f['enosys_error']})", "oops_panic_lines": f" (init_exit_panic={f['init_exit_panic']}, kernel_oops={f['kernel_oops']})", "netbpfload_lines": f" (version_block={f['netbpfload_version_block']})"}.get(key, "")
        print(f"{label}: {len(xs)}{extra}")
        for x in xs[:10]: print("  " + x)
        if len(xs) > 10: print(f"  ... (+{len(xs) - 10} more)")
    bc = f["sys_boot_completed"]
    print("sys.boot_completed: " + (bc if bc is not None else "not captured") + (" (source: recovery/TWRP)" if f["capture_context"].startswith("recovery") else ""))
    print(f"vbmeta flags: {f['vbmeta_flags'] if f['vbmeta_flags'] is not None else 'not captured'} (ok={f['vbmeta_flags_ok']}); installer errors: {len(f['installer_errors'])} (failed={f['installer_failed']})")
    for x in f["installer_errors"][:10]: print("  " + x)
    print("\n== (b) PROBABLE CAUSE ==")
    p = res["primary_cause"]
    if p:
        print(f"# {p['id']} — {p['title']} [certainty: {p['certainty']}; score {p['score']}]\nEvidence:")
        for x in p["evidence"]: print("  - " + x)
    else:
        print("Undetermined (no cause with at least medium certainty).")
    others = [m for m in res["matches"] if (not p or m["id"] != p["id"]) and m["certainty"] in ("high", "medium")]
    if others:
        print("Other compatible causes:")
        for m in others: print(f"  - #{m['id']} {m['title']} [{m['certainty']}; score {m['score']}]")
    print("\n== (c) NEXT ACTION ==\n" + res["next_action"])

def main(argv=None):
    ap = argparse.ArgumentParser(); ap.add_argument("log_dir"); ap.add_argument("--json", action="store_true")
    a = ap.parse_args(argv); root = Path(a.log_dir)
    if not root.is_dir(): print(f"Error: not a directory: {root}", file=sys.stderr); return 2
    res = triage(root)
    print(json.dumps(res, indent=2, ensure_ascii=False)) if a.json else show(res)
    return 0

if __name__ == "__main__":
    sys.exit(main())
