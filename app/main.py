from fastapi import FastAPI
from fastapi.responses import HTMLResponse, JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from .nlu import detect_intent, respond_to_intent
from .retriever import Retriever
import json, os, time

BASE_DIR = os.path.dirname(os.path.dirname(__file__))
KNOWLEDGE_PATH = os.path.join(BASE_DIR, "app", "knowledge", "faqs_es.json")

with open(KNOWLEDGE_PATH, "r", encoding="utf-8") as f:
    FAQS = json.load(f)

retriever = Retriever([f"{x['question']} || {x['answer']}" for x in FAQS])

app = FastAPI(title="Farmer Bot", version="1.0.2")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

static_dir = os.path.join(BASE_DIR, "static")
app.mount("/static", StaticFiles(directory=static_dir), name="static")

@app.get("/", response_class=HTMLResponse)
def index():
    with open(os.path.join(static_dir, "index.html"), "r", encoding="utf-8") as f:
        html = f.read()
    return HTMLResponse(content=html, media_type="text/html; charset=utf-8")

@app.post("/chat")
async def chat(payload: dict):
    q = (payload.get("message") or "").strip()
    if not q:
        return JSONResponse({"answer": "Escribe una pregunta."})
    intent = detect_intent(q)
    if intent:
        ans = respond_to_intent(intent, q)
        return JSONResponse({"answer": ans, "intent": intent})
    doc, score, idx = retriever.query(q)
    if score >= 0.12:
        pair = FAQS[idx]
        return JSONResponse({"answer": pair["answer"], "matched": pair["question"], "score": round(score, 3)})
    return JSONResponse({"answer": "No tengo una respuesta directa. Intenta con: 'plaga', 'fertilización', 'riego', 'siembra', 'suelo' o menciona el cultivo."})

@app.get("/healthz")
def healthz():
    return {"status": "ok", "ts": time.time()}
