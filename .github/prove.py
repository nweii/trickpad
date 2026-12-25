"""Break each guarded thing in a clean worktree and report which check notices.
Usage: python3 prove.py ROOT [--dry]"""
import subprocess, sys, os, time
root = sys.argv[1]; dry = "--dry" in sys.argv
G = "src/jitouch/Jitouch/Gesture.m"; A = "src/jitouch/Jitouch/JitouchAppDelegate.m"
T = "src/TraceAnalyzer.m"; R = "src/TraceReplayCheck.m"; B = "scripts/build.sh"
F = "fixtures/trace/interaction-replay.synthetic.json"
CASES = [
 ("analyzer: repeated sequence accepted", T, "if (sequence <= previous) return nil;", "", "trace-analyzer"),
 ("analyzer: schema ignored", T, '![[manifest objectForKey:@"schema"] isEqual:@1] ||', "", "trace-analyzer"),
 ("analyzer: false negatives zeroed", T, '@"false_negative": @(fn)', '@"false_negative": @0', "trace-analyzer"),
 ("analyzer: under-dispatch zeroed", T, '@"under": @(underCount)', '@"under": @0', "trace-analyzer"),
 ("replay: no cases", F, None, '{"schema": 1, "cases": []}', "trace-replay"),
 ("replay: unknown event", F, '"type": "drag"', '"type": "dragg"', "trace-replay"),
 ("config: dispatch site commented out", G, 'dispatchExclusiveCommand(@"One-Fix One-Slide", TRACKPAD,', '// dispatchExclusiveCommand(@"One-Fix One-Slide", TRACKPAD,', "config"),
 ("config: direct dispatch of a denylisted gesture", G, 'dispatchExclusiveCommand(@"One-Fix One-Slide", TRACKPAD,', 'dispatchCommand(@"Thumb", TRACKPAD); dispatchExclusiveCommand(@"One-Fix One-Slide", TRACKPAD,', "config"),
 ("runner: compile error is reported", R, "int main(", "broken int main(", "trace-replay"),
 ("build: MenuPath.m left out", B, '  "$ROOT/src/MenuPath.m" \\\n', "", None),
 ("build: representedObject on a label button", A, "traceLabelButtons = [buttons copy];", "traceLabelButtons = [buttons copy]; [(NSButton *)[buttons lastObject] setRepresentedObject:nil];", None),
]
env = dict(os.environ)
for name, f, old, new, check in CASES:
    p = f"{root}/{f}"; src = open(p).read()
    if old is not None and src.count(old) != 1:
        print(f"SETUP-ERROR {name}: {src.count(old)} matches"); continue
    if dry: print("applies:", name); continue
    try:
        open(p, "w").write(new if old is None else src.replace(old, new))
        e = dict(env, **({"CHECK_FILTER": check} if check else {})); t = time.time()
        r = subprocess.run([f"{root}/scripts/{'check' if check else 'build'}.sh"], capture_output=True, text=True, env=e)
        out = (r.stdout + r.stderr)
        noticed = r.returncode != 0 or (not check and "warning:" in out)
        lines = [l for l in out.splitlines() if l.strip()]
        if not check: lines = [l for l in lines if "warning:" in l or "error" in l or "Undefined" in l or "MGMenu" in l] or lines
        print(f"{'NOTICED' if noticed else 'MISSED '} exit={r.returncode} {time.time()-t:.0f}s {name}\n    " + "\n    ".join(lines[-4:]))
    finally:
        open(p, "w").write(src)
