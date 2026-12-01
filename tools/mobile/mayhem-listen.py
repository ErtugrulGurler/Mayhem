#!/data/data/com.termux/files/usr/bin/python
"""Receive untrusted wake-up hints; only fetch the fixed public preview branch.

Default: one automatic fast-forward, only while the user keeps Godot closed.
--watch: fetch-only background listener, safe with Godot open.
"""
import argparse
import json
import pathlib
import shutil
import subprocess
import sys
import time
import urllib.request
import urllib.error
import os
import fcntl

PROJECT = pathlib.Path.home() / "storage/shared/GodotProjects/Mayhem"
REMOTE = "https://github.com/ErtugrulGurler/Mayhem.git"
REF = "refs/remotes/origin/preview/pip-mobile"
URL = "https://ntfy.sh/mayhem-preview-pip-mobile-4c2089ffe78d/json?since=latest"
STATE = pathlib.Path.home() / ".local/state/mayhem"
STATE.mkdir(parents=True, exist_ok=True)
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("--watch", action="store_true", help="Fetch validated updates, but never modify the working tree or cache.")
args=parser.parse_args()

def log(s):
    print(time.strftime("%H:%M:%S"), s, flush=True)

def git(*a, check=True):
    return subprocess.run(["git","-C",str(PROJECT),*a],check=check,text=True,
                          stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=120)

def sha(ref):
    return git("rev-parse",ref).stdout.strip()

def ancestor(a,b):
    r=git("merge-base","--is-ancestor",a,b,check=False)
    if r.returncode not in (0,1):
        raise RuntimeError("Cannot determine ancestry: "+r.stderr)
    return r.returncode==0

def check_update():
    # Explicit fixed URL: never use a remote, path or command supplied by ntfy.
    git("fetch","--no-tags",REMOTE,"refs/heads/preview/pip-mobile:"+REF)
    current,target=sha("HEAD"),sha(REF)
    if current==target:
        return False
    if ancestor(target,current):
        log("Local HEAD is newer than validated preview; no downgrade.")
        return False
    if not ancestor(current,target):
        raise RuntimeError("Local history diverged; no changes made.")
    if args.watch:
        if not pending.exists() or pending.read_text().strip()!=target:
            pending.write_text(target+"\n")
            log("Validated preview fetched: "+target[:7]+". Working tree unchanged.")
        return False
    # The phone is a test checkout. Back up editor-only project settings, never discard other changes.
    if git("diff","--cached","--name-only").stdout.strip():
        raise RuntimeError("Staged changes present; refusing automatic update.")
    changed=git("diff","--name-only","-z").stdout.split("\0")
    changed=[p for p in changed if p]
    if changed:
        if changed != ["project.godot"]:
            raise RuntimeError("Tracked local changes beyond project.godot; refusing automatic update.")
        backup=STATE/("project.godot."+str(time.time_ns())+".backup")
        shutil.copy2(PROJECT/"project.godot",backup)
        git("restore","--worktree","--","project.godot")
        log("Editor settings backed up: "+str(backup))
    if git("ls-files","--",".godot").stdout.strip():
        raise RuntimeError("Tracked cache files detected; refusing cache deletion.")
    if git("ls-tree","-r","--name-only",target,".godot").stdout.strip():
        raise RuntimeError("Target contains tracked cache; refusing update.")
    cache=PROJECT/".godot"
    if cache.is_symlink():
        raise RuntimeError("Cache is a symlink; refusing deletion.")
    git("merge","--ff-only",target)
    if cache.exists():
        shutil.rmtree(cache)
    pending.unlink(missing_ok=True)
    log("UPDATED "+sha("HEAD")[:7]+" | cache cleared. You may open Godot.")
    return True

pending=STATE/"pending"
lock=(STATE/"listener.lock").open("a")
try:
    fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
except BlockingIOError:
    sys.exit("Another MAYHEM listener is active; stop it first.")

if not PROJECT.is_dir():
    sys.exit("MAYHEM project directory not found.")
if args.watch:
    log("WATCH mode: fetch-only; project/cache will not be changed.")
else:
    log("ARMED: close Godot completely now and keep it closed until UPDATED or Ctrl+C.")
    log("Press Enter to confirm Godot is closed.")
    if not sys.stdin.isatty():
        sys.exit("Interactive confirmation required for working-tree updates.")
    input()
last_check=0.0
try:
    while True:
        try:
            # Also check on connect/reconnect to recover missed notifications.
            if check_update():
                break
            last_check=time.monotonic()
            log("Listening for successful pipeline signal...")
            request=urllib.request.Request(URL,headers={"User-Agent":"MayhemPreview/1.0"})
            with urllib.request.urlopen(request,timeout=90) as stream:
                for line in stream:
                    try:
                        event=json.loads(line)
                    except (ValueError,UnicodeError):
                        continue
                    if event.get("event")!="message" or event.get("message")!="preview-ready":
                        continue
                    # A public topic is a hint, not authorization. Debounce spurious messages.
                    delay=max(0,30-(time.monotonic()-last_check))
                    if delay:
                        time.sleep(delay)
                    if check_update():
                        sys.exit(0)
                    last_check=time.monotonic()
        except (subprocess.CalledProcessError,subprocess.TimeoutExpired,urllib.error.URLError,TimeoutError,OSError) as e:
            log("Connection/update unavailable; reconnecting: "+str(e)[:200])
        except RuntimeError as e:
            sys.exit(str(e))
        time.sleep(15)
except KeyboardInterrupt:
    log("Listener stopped. No further automatic updates.")
