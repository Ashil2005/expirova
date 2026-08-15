"""Serve a local, offline single-box labelling page for Expiro date-panel samples."""

from __future__ import annotations

import argparse
import json
import mimetypes
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote, urlparse

from jsonschema import Draft202012Validator, FormatChecker

IMAGE_SUFFIXES = {".jpg", ".jpeg", ".png", ".webp"}

PAGE = r"""<!doctype html><meta charset="utf-8"><title>Expiro offline label helper</title>
<style>body{font:14px system-ui;margin:20px;max-width:1100px}main{display:grid;grid-template-columns:2fr 1fr;gap:20px}canvas{border:1px solid #888;max-width:100%;height:auto}label{display:block;margin:7px 0}input,select{width:100%;box-sizing:border-box}button{margin:8px 4px 0 0}#status{white-space:pre-wrap;color:#063}</style>
<h1>Expiro offline label helper</h1><p>Draw one box around the expiry panel, fill ground truth, then save. Labels append locally as JSONL.</p>
<main><section><canvas id="canvas"></canvas><p id="photo"></p><button onclick="previous()">Previous</button><button onclick="next()">Next</button></section><section>
<label>SKU ID<input id="sku" required></label><label>Category<input id="category" value="unknown" required></label><label>Device model<input id="device" value="manual-label-entry" required></label>
<label>Distance (cm)<input id="distance" type="number" value="20" min="0" step="0.1"></label><label>Angle (degrees)<input id="angle" type="number" value="0" min="-90" max="90" step="0.1"></label>
<label>Lighting<select id="lighting"><option>daylight</option><option selected>fluorescent</option><option>warm_led</option><option>low_light</option><option>mixed</option></select></label><label>Polarized<select id="polarized"><option value="false" selected>No</option><option value="true">Yes</option></select></label>
<label>Degradation tags (comma-separated)<input id="tags" placeholder="faded_ink,glare"></label><label>Panel label<select id="panel"><option>EXP</option><option>MFG</option><option>LOT</option><option selected>MIXED</option></select></label><label>Evaluation target<select id="target"><option selected>EXP</option><option>MFG</option><option>BATCH</option><option>LOT</option><option>REJECTED</option></select></label>
<label>EXP raw text<input id="expRaw"></label><label>EXP normalised date (YYYY-MM-DD)<input id="expDate"></label><label>MFG raw text<input id="mfgRaw"></label><label>MFG normalised date (YYYY-MM-DD)<input id="mfgDate"></label><label>LOT raw text<input id="lotRaw"></label>
<button onclick="save()">Validate and append label</button><p id="status"></p></section></main>
<script>
let photos=[],i=0,img=new Image(),box=null,start=null;const canvas=document.querySelector('#canvas'),ctx=canvas.getContext('2d');
const value=id=>document.querySelector('#'+id).value.trim();
async function init(){photos=await (await fetch('/api/photos')).json();if(!photos.length){status('No images found.');return}show()}
function show(){box=null;const path=photos[i];document.querySelector('#photo').textContent=`${i+1}/${photos.length}: ${path}`;document.querySelector('#sku').value='';img.onload=()=>{canvas.width=img.naturalWidth;canvas.height=img.naturalHeight;draw()};img.src='/images/'+encodeURIComponent(path)}
function draw(){ctx.drawImage(img,0,0);if(box){ctx.strokeStyle='#f00';ctx.lineWidth=Math.max(2,canvas.width/500);ctx.strokeRect(box.x,box.y,box.w,box.h)}}
function point(event){const r=canvas.getBoundingClientRect();return{x:(event.clientX-r.left)*canvas.width/r.width,y:(event.clientY-r.top)*canvas.height/r.height}}
canvas.onpointerdown=e=>{start=point(e);box=null;canvas.setPointerCapture(e.pointerId)};canvas.onpointermove=e=>{if(!start)return;const p=point(e);box={x:Math.min(start.x,p.x),y:Math.min(start.y,p.y),w:Math.abs(p.x-start.x),h:Math.abs(p.y-start.y)};draw()};canvas.onpointerup=()=>{start=null;draw()};
function previous(){i=(i-1+photos.length)%photos.length;show()}function next(){i=(i+1)%photos.length;show()}function status(message){document.querySelector('#status').textContent=message}
async function save(){if(!box||box.w<2||box.h<2){status('Draw a non-empty date-panel box first.');return}const path=photos[i],sample=path.split('/').pop().replace(/\.[^.]+$/,'');const tags=value('tags').split(',').map(x=>x.trim()).filter(Boolean);const evidence=(raw,date)=>({raw_text:raw||null,normalized_date:date||null});const record={schema_version:'expiro.dataset.label.v1',sample_id:sample,sku_id:value('sku'),category:value('category'),image_path:path,degradation_tags:tags,capture_metadata:{device_model:value('device'),capture_timestamp:new Date().toISOString(),distance_cm:Number(value('distance')),angle_degrees:Number(value('angle')),lighting:value('lighting'),polarized:value('polarized')==='true'},ground_truth:{expiry:evidence(value('expRaw'),value('expDate')),manufacturing:evidence(value('mfgRaw'),value('mfgDate')),lot:evidence(value('lotRaw'),null)},date_panels:[{label:value('panel'),x:box.x/canvas.width,y:box.y/canvas.height,width:box.w/canvas.width,height:box.h/canvas.height}],date_class:value('target'),split:'unassigned'};const response=await fetch('/api/labels',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(record)});const body=await response.json();status(response.ok?`Saved ${body.sample_id}.`:`Not saved: ${body.error}`)}
init();
</script>"""


class LabelHandler(BaseHTTPRequestHandler):
    """Serves local files and rejects anything that is not schema-valid label data."""

    def do_GET(self) -> None:  # noqa: N802
        """Returns the local page, photo list, or a photo constrained to the configured root."""

        path = urlparse(self.path).path
        if path == "/":
            self._send(HTTPStatus.OK, PAGE.encode("utf-8"), "text/html; charset=utf-8")
        elif path == "/api/photos":
            photos = [photo.relative_to(self.server.photos).as_posix() for photo in self.server.photos.rglob("*") if photo.suffix.lower() in IMAGE_SUFFIXES]
            self._json(HTTPStatus.OK, sorted(photos))
        elif path.startswith("/images/"):
            self._send_photo(unquote(path.removeprefix("/images/")))
        else:
            self._json(HTTPStatus.NOT_FOUND, {"error": "Unknown path."})

    def do_POST(self) -> None:  # noqa: N802
        """Validates and appends a label without contacting any remote service."""

        if urlparse(self.path).path != "/api/labels":
            self._json(HTTPStatus.NOT_FOUND, {"error": "Unknown path."})
            return
        try:
            length = int(self.headers.get("Content-Length", "0"))
            payload = json.loads(self.rfile.read(length))
            errors = sorted(self.server.validator.iter_errors(payload), key=lambda error: list(error.path))
            if errors:
                raise ValueError(errors[0].message)
            self._safe_photo(str(payload["image_path"]))
            self.server.labels.parent.mkdir(parents=True, exist_ok=True)
            with self.server.labels.open("a", encoding="utf-8") as output:
                output.write(json.dumps(payload, sort_keys=True) + "\n")
            self._json(HTTPStatus.CREATED, {"sample_id": payload["sample_id"]})
        except (ValueError, json.JSONDecodeError) as error:
            self._json(HTTPStatus.BAD_REQUEST, {"error": str(error)})

    def _send_photo(self, relative_path: str) -> None:
        try:
            path = self._safe_photo(relative_path)
            self._send(HTTPStatus.OK, path.read_bytes(), mimetypes.guess_type(path.name)[0] or "application/octet-stream")
        except (OSError, ValueError):
            self._json(HTTPStatus.NOT_FOUND, {"error": "Photo not found."})

    def _safe_photo(self, relative_path: str) -> Path:
        candidate = (self.server.photos / relative_path).resolve()
        if not candidate.is_file() or self.server.photos not in candidate.parents:
            raise ValueError("Image path escapes the configured photo directory.")
        return candidate

    def _json(self, status: HTTPStatus, payload: object) -> None:
        self._send(status, json.dumps(payload).encode("utf-8"), "application/json")

    def _send(self, status: HTTPStatus, body: bytes, content_type: str) -> None:
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


def main() -> int:
    """Starts the offline helper and prints the only local URL a labeller needs."""

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--photos", required=True, type=Path)
    parser.add_argument("--labels", required=True, type=Path)
    parser.add_argument("--schema", type=Path, default=Path("dataset/schema/label.schema.json"))
    parser.add_argument("--port", type=int, default=8765)
    arguments = parser.parse_args()
    schema = json.loads(arguments.schema.read_text(encoding="utf-8"))
    server = ThreadingHTTPServer(("127.0.0.1", arguments.port), LabelHandler)
    server.photos = arguments.photos.resolve()
    server.labels = arguments.labels.resolve()
    server.validator = Draft202012Validator(schema, format_checker=FormatChecker())
    print(f"Open http://127.0.0.1:{arguments.port} (Ctrl+C to stop)")
    server.serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
