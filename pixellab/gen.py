# PixelLab 생성기: job.json의 작업을 순서대로 요청 → 완료까지 대기 → 그림을 out/<이름>/ 에 저장
import json, os, sys, time, urllib.request, urllib.error, base64
API = "https://api.pixellab.ai/v2"
T = os.environ.get("PIXELLAB_TOKEN", "")
if not T: sys.exit("토큰 없음")

def req(method, path, body=None, auth=True):
    url = path if path.startswith("http") else API + path
    h = {"Content-Type": "application/json", "User-Agent": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/131.0 Safari/537.36", "Accept": "*/*"}
    if auth and url.startswith(API): h["Authorization"] = "Bearer " + T
    r = urllib.request.Request(url, data=json.dumps(body).encode() if body is not None else None, headers=h, method=method)
    try:
        with urllib.request.urlopen(r, timeout=120) as f:
            d = f.read()
            return json.loads(d) if f.headers.get_content_type() == "application/json" else d
    except urllib.error.HTTPError as e:
        msg = e.read()[:800].decode(errors="replace")
        print("HTTP", e.code, method, path, msg)
        if e.code == 429: return {"_429": msg}
        return None

def wait(job):
    for _ in range(400):
        j = req("GET", f"/background-jobs/{job}")
        st = (j or {}).get("status")
        if st not in ("processing", "pending", "queued", None): return j
        time.sleep(5)
    return None

def save(obj, out, pre=""):
    # 응답 안의 이미지(URL·base64)를 모두 찾아 저장
    n = 0
    if isinstance(obj, dict):
        if obj.get("type") == "base64" and obj.get("base64"):
            open(f"{out}/{pre or 'img'}.png", "wb").write(base64.b64decode(obj["base64"])); return 1
        for k, v in obj.items(): n += save(v, out, f"{pre}_{k}" if pre else k)
    elif isinstance(obj, list):
        for i, v in enumerate(obj): n += save(v, out, f"{pre}_{i}")
    elif isinstance(obj, str) and obj.startswith("http") and any(x in obj.lower() for x in (".png", ".gif", "image", "storage", "blob")):
        d = req("GET", obj, auth=False)
        if isinstance(d, bytes) and d[:4] == b"\x89PNG":
            open(f"{out}/{pre}.png", "wb").write(d); return 1
    return n

import re
def animate_chunked(b):
    # 동시 작업 칸이 모자라면 방향을 나눠서 같은 동작 묶음에 추가
    left = list(b["directions"]); gid = None; last = None
    while left:
        n = len(left)
        for _ in range(60):
            body = dict(b, directions=left[:n])
            if gid: body["animation_group_id"] = gid
            r = req("POST", "/animate-character", body)
            if r and "_429" in r:
                m = re.search(r"Available: (\d+)", r["_429"]); a = int(m.group(1)) if m else 0
                if a > 0 and a < n: n = a; continue
                time.sleep(20); continue
            break
        if not r or "_429" in r: print("포기", left); break
        gid = r.get("animation_group_id") or gid; last = r
        for jb in r.get("background_job_ids", []): wait(jb)
        left = left[n:]
    return {"character_id": b["character_id"], **({} if last is None else {k: v for k, v in last.items() if k != "background_job_ids"})}

job = json.load(open(sys.argv[1])); root = sys.argv[2]; ids = {}
print("잔액:", json.dumps(req("GET", "/balance")))
for t in job["tasks"]:
    out = f"{root}/{t['name']}"; os.makedirs(out, exist_ok=True)
    print("==", t["name"], t.get("path", "fetch"))
    if t.get("schema"):
        o = req("GET", API + "/openapi.json", auth=False)
        if isinstance(o, bytes): o = json.loads(o)
        def rs(x, d=0):
            if d > 6: return x
            if isinstance(x, dict):
                if "$ref" in x: return rs(o["components"]["schemas"][x["$ref"].split("/")[-1]], d + 1)
                return {k: rs(v, d + 1) for k, v in x.items()}
            if isinstance(x, list): return [rs(v, d + 1) for v in x]
            return x
        if t.get("components"): json.dump({k: o["components"]["schemas"].get(k) for k in t["components"]}, open(f"{out}/components.json", "w"), ensure_ascii=False, indent=1)
        open(f"{out}/paths.txt", "w").write("\n".join(o["paths"]))
        json.dump({k: rs(o["paths"].get(k)) for k in t["schema"]}, open(f"{out}/schema.json", "w"), ensure_ascii=False, indent=1)
        continue
    b = t.get("body", {})
    if str(b.get("character_id", "")).startswith("@"): b["character_id"] = ids.get(b["character_id"][1:], "")
    if t.get("path") == "/animate-character" and len(b.get("directions", [])) > 1:
        r = animate_chunked(b); jobs_done = True
    else:
        r = {"character_id": t["fetch"]} if t.get("fetch") else req("POST", t["path"], t["body"]); jobs_done = False
    if not r: continue
    if not t.get("fetch"): json.dump(r, open(f"{out}/resp.json", "w"), ensure_ascii=False, indent=1)
    if not t.get("fetch"): print("응답:", {k: v for k, v in r.items() if k != "usage"}, "사용:", r.get("usage"))
    jobs = [] if jobs_done else r.get("background_job_ids") or ([r["background_job_id"]] if r.get("background_job_id") else [])
    for jb in jobs:
        j = wait(jb); print("작업", jb, (j or {}).get("status"))
        if j: save(j.get("last_response"), out, "job"); json.dump(j, open(f"{out}/job.json", "w"), ensure_ascii=False, indent=1)
    if not jobs and not r.get("character_id"): print("저장", save(r, out, "r"))
    if r.get('object_id'):
        oj = req('GET', f"/objects/{r['object_id']}")
        if isinstance(oj, dict): json.dump(oj, open(f'{out}/object.json', 'w'), ensure_ascii=False, indent=1); print('물건 저장', save(oj, out, 'o'))
    cid = r.get("character_id") or t.get("body", {}).get("character_id")
    if cid: ids[t["name"]] = cid
    if cid and (t.get("save", True)):
        c = req("GET", f"/characters/{cid}")
        if c:
            json.dump({k: v for k, v in c.items()}, open(f"{out}/info.json", "w"), ensure_ascii=False, indent=1)
            print("캐릭터:", c.get("id"), c.get("width"), c.get("height"), c.get("status"), "저장", save(c, out, "c"))
print("잔액:", json.dumps(req("GET", "/balance")))
