# Crea estructura y archivos del proyecto Farmer Bot (ES) sin descargas
$base = Join-Path $PWD "farmer-bot"
New-Item -ItemType Directory -Force -Path $base | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $base "app\knowledge") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $base "static") | Out-Null

function Write-UTF8File($path, $content) {
  $dir = Split-Path $path
  if (!(Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
  $enc = [System.Text.UTF8Encoding]::new($false)
  [System.IO.File]::WriteAllBytes($path, $enc.GetBytes($content))
}

$readme = @'
# Farmer Bot — Chatbot básico para consultas agrícolas (ES)
Demo local:
python -m venv .venv
.\.venv\Scripts\activate
pip install -r requirements.txt
python run.py
Abrir: http://127.0.0.1:8000
'@
Write-UTF8File (Join-Path $base "README.md") $readme

$req = @'
fastapi==0.115.2
uvicorn==0.30.6
'@
Write-UTF8File (Join-Path $base "requirements.txt") $req

$run = @'
import uvicorn
if __name__ == "__main__":
    uvicorn.run("app.main:app", host="0.0.0.0", port=8000, reload=False)
'@
Write-UTF8File (Join-Path $base "run.py") $run

$main = @'
from fastapi import FastAPI
from fastapi.responses import HTMLResponse, FileResponse, JSONResponse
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

app = FastAPI(title="Farmer Bot", version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True, allow_methods=["*"], allow_headers=["*"])

static_dir = os.path.join(BASE_DIR, "static")
app.mount("/static", StaticFiles(directory=static_dir), name="static")

@app.get("/", response_class=HTMLResponse)
def index():
    return FileResponse(os.path.join(static_dir, "index.html"))

@app.post("/chat")
async def chat(payload: dict):
    q = (payload.get("message") or "").strip()
    if not q:
        return JSONResponse({"answer": "Escribe una pregunta."})
    intent = detect_intent(q)
    if intent:
        return JSONResponse({"answer": respond_to_intent(intent, q), "intent": intent})
    doc, score, idx = retriever.query(q)
    if score >= 0.12:
        pair = FAQS[idx]
        return JSONResponse({"answer": pair["answer"], "matched": pair["question"], "score": round(score, 3)})
    return JSONResponse({"answer": "No tengo una respuesta directa. Intenta con: 'plaga', 'fertilización', 'riego', 'siembra', 'suelo' o menciona el cultivo."})

@app.get("/healthz")
def healthz():
    return {"status": "ok", "ts": time.time()}
'@
Write-UTF8File (Join-Path $base "app\main.py") $main

$nlu = @'
import re
INTENT_KEYWORDS = {
    "greeting": ["hola", "buenas", "saludos"],
    "siembra": ["sembrar", "siembra", "germinación", "trasplante", "calendario"],
    "riego": ["riego", "regar", "frecuencia", "goteo", "aspersión"],
    "fertilizacion": ["fertiliz", "abono", "nutrición", "npk", "compost", "cal dolomítica"],
    "plagas": ["plaga", "insecto", "pulgón", "minador", "gusano", "trips", "mosca blanca"],
    "enfermedades": ["hongo", "roya", "mildiu", "tizón", "bacteria", "mancha"],
    "suelo": ["ph", "suelo", "textura", "materia orgánica", "drenaje"],
    "postcosecha": ["poscosecha", "postcosecha", "almacenamiento", "curado"],
    "seguridad": ["veneno", "toxicidad", "equipo de protección", "epi", "etiqueta"]
}
def normalize(text: str) -> str:
    return re.sub(r"[^a-záéíóúñü0-9\s]", " ", text.lower())
def detect_intent(text: str):
    t = normalize(text)
    for intent, kws in INTENT_KEYWORDS.items():
        if any(kw in t for kw in kws):
            return intent
    return None
def respond_to_intent(intent: str, text: str) -> str:
    t = normalize(text)
    cultivos = ["maíz","frijol","arroz","yuca","café","plátano","banano","papa","tomate","cebolla","cacao"]
    cultivo_mencionado = next((c for c in cultivos if c in t), None)
    if intent == "greeting":
        return "Hola. Pregunta sobre siembra, riego, fertilización, plagas o suelo. Puedes mencionar el cultivo."
    if intent == "siembra":
        base = "Regla general: semilla sana, suelo con buen drenaje, pH 5.5–7.0, materia orgánica ≥2%."
        if cultivo_mencionado == "maíz":
            return base + " Para maíz: 70–80 cm entre surcos; 20–25 cm entre plantas; profundidad 3–5 cm."
        if cultivo_mencionado == "frijol":
            return base + " Para frijol: 50–60 cm entre surcos; 10–15 cm entre plantas; tutorado si es trepador."
        if cultivo_mencionado == "tomate":
            return base + " Para tomate: almácigo 25–30 días; trasplante con 4–5 hojas; 1.2–1.5 m entre hileras; 30–40 cm entre plantas."
        return base
    if intent == "riego":
        return "Riego: humedad sin encharcar; goteo recomendado; regar temprano o tarde."
    if intent == "fertilizacion":
        return "Compost 0.5–1 kg/m²; NPK inicial balanceado; luego N y K; cal si pH < 5.5."
    if intent == "plagas":
        return "Manejo integrado: monitoreo, trampas amarillas, retirar hojas, jabón potásico/aceite, rotar modos de acción."
    if intent == "enfermedades":
        return "Prevención: ventilación, riego por la mañana, no mojar follaje, desinfección, biocontrol preventivo."
    if intent == "suelo":
        return "Suelo: pH 6–6.8; aumentar materia orgánica; evitar compactación; curvas de nivel; camas elevadas."
    if intent == "postcosecha":
        return "Cosechar en horas frescas, evitar golpes, clasificar, curar tubérculos, ventilar, almacenar seco y fresco."
    if intent == "seguridad":
        return "Leer etiqueta, usar EPP, no comer/fumar, preparar en sombra, triple lavado, lejos de niños."
    return "No identifiqué la intención."
'@
Write-UTF8File (Join-Path $base "app\nlu.py") $nlu

$retriever = @'
import math, re
from collections import Counter, defaultdict
SPANISH_STOPWORDS = {"de","la","que","el","en","y","a","los","del","se","las","por","un","para","con","no","una","su","al","lo","como","más","pero","sus","le","ya","o","fue","ha","sí","porque","esta","son","entre","cuando","muy","sin","sobre","también","me","hasta","hay","donde","quien","desde","todo","nos","durante","todos","uno","les","ni","contra","otros","ese","eso","ante","ellos","e","esto","mí","antes","algunos","qué","unos","yo","otro","otras","otra","él","tanto","esa","estos","mucho","quienes","nada","muchos","cual","poco","ella","estar","estas","algunas","algo","nosotros","mi","mis","tú","te","ti","tu","tus","ellas","nosotras","vosotros","vosotras","os","mío","mía","míos","mías","tuyo","tuya","tuyos","tuyas","suyo","suya","suyos","suyas","nuestro","nuestra","nuestros","nuestras","vuestro","vuestra","vuestros","vuestras","esos","esas","estoy","estás","está","estamos","estáis","están"}
def tokenize(text):
    text = text.lower()
    text = re.sub(r"[^a-záéíóúñü0-9\s]", " ", text)
    return [t for t in text.split() if t not in SPANISH_STOPWORDS and len(t) > 2]
class Retriever:
    def __init__(self, documents):
        self.documents = documents
        self.doc_tokens = [tokenize(d) for d in documents]
        self.df = defaultdict(int)
        for toks in self.doc_tokens:
            for term in set(toks):
                self.df[term] += 1
        self.N = len(documents)
    def vectorize(self, toks):
        tf = Counter(toks)
        vec = {}
        for term, f in tf.items():
            idf = math.log((self.N + 1) / (1 + self.df.get(term, 0))) + 1.0
            vec[term] = f * idf
        return vec
    @staticmethod
    def cosine(a, b):
        if not a or not b: return 0.0
        dot = sum(a.get(k,0.0)*b.get(k,0.0) for k in set(a)|set(b))
        na = math.sqrt(sum(v*v for v in a.values()))
        nb = math.sqrt(sum(v*v for v in b.values()))
        if na==0 or nb==0: return 0.0
        return dot/(na*nb)
    def query(self, text):
        q_vec = self.vectorize(tokenize(text))
        best_score, best_idx = -1.0, -1
        for i, toks in enumerate(self.doc_tokens):
            s = self.cosine(q_vec, self.vectorize(toks))
            if s > best_score:
                best_score, best_idx = s, i
        best_doc = self.documents[best_idx] if best_idx >= 0 else ""
        return best_doc, float(best_score), best_idx
'@
Write-UTF8File (Join-Path $base "app\retriever.py") $retriever

$faqs = @'
[
  {"question":"¿Cómo preparo el suelo para hortalizas?","answer":"Retire malezas, incorpore 2–5 kg/m² de compost, camas elevadas, pH 6–6.8."},
  {"question":"¿Cuándo regar el tomate?","answer":"Humedad constante sin encharcar; riegue en la mañana; goteo recomendado; evitar mojar follaje."},
  {"question":"¿Qué hacer contra pulgones?","answer":"Monitoreo, benéficos, jabón potásico/aceite en ataques leves, retirar brotes muy afectados."},
  {"question":"¿Cómo corregir pH ácido en el suelo?","answer":"Aplicar cal agrícola o dolomítica según análisis; incorporar; medir en 4–6 semanas."},
  {"question":"¿Distancia de siembra en maíz?","answer":"70–80 cm entre surcos; 20–25 cm entre plantas; profundidad 3–5 cm."},
  {"question":"¿Cómo prevenir hongos?","answer":"Ventilación, riego temprano, no mojar follaje, desinfección, biocontrol preventivo."},
  {"question":"¿Cómo almacenar papa?","answer":"Curar 10–14 días en sombra ventilada; luego 7–10°C, seco y oscuro."},
  {"question":"¿Abono inicial recomendado?","answer":"Compost y NPK inicial balanceado; ajustar con análisis; cal si pH < 5.5."},
  {"question":"¿Cómo controlar mosca blanca?","answer":"Trampas amarillas, retirar hojas infestadas, jabón/aceite, evitar insecticidas de amplio espectro."}
]
'@
Write-UTF8File (Join-Path $base "app\knowledge\faqs_es.json") $faqs

$index = @'
<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Farmer Bot</title><link rel="stylesheet" href="/static/style.css"></head><body><div class="container"><header><h1>Farmer Bot</h1><p>Chatbot básico para consultas agrícolas</p></header><main id="chat"><div id="messages"></div><div class="input-row"><input id="msg" placeholder="Escribe tu pregunta..."><button id="send">Enviar</button></div></main><footer><small>Educativo. Verificar con técnico/a agropecuario/a si se requiere.</small></footer></div><script src="/static/app.js"></script></body></html>
'@
Write-UTF8File (Join-Path $base "static\index.html") $index

$style = @'
.container{max-width:760px;margin:40px auto;padding:16px;border:1px solid #e5e7eb;border-radius:12px;font-family:system-ui,Segoe UI,Roboto,Arial}
header{margin-bottom:12px}
#messages{height:420px;overflow:auto;border:1px solid #e5e7eb;border-radius:8px;padding:12px;background:#fafafa}
.msg{padding:10px 12px;border-radius:10px;margin:8px 0;max-width:80%}
.me{background:#e0f2fe;margin-left:auto}
.bot{background:#eef2ff;margin-right:auto}
.input-row{display:flex;gap:8px;margin-top:12px}
input{flex:1;padding:10px;border-radius:8px;border:1px solid #cbd5e1}
button{padding:10px 14px;border:none;border-radius:8px;background:#3b82f6;color:white;cursor:pointer}
button:hover{opacity:.9}
'@
Write-UTF8File (Join-Path $base "static\style.css") $style

$appjs = @'
const messages=document.getElementById("messages");
const input=document.getElementById("msg");
const sendBtn=document.getElementById("send");
function addMsg(t,who="bot"){const d=document.createElement("div");d.className="msg "+(who==="me"?"me":"bot");d.textContent=t;messages.appendChild(d);messages.scrollTop=messages.scrollHeight;}
sendBtn.addEventListener("click",async()=>{const text=input.value.trim();if(!text)return;addMsg(text,"me");input.value="";const res=await fetch("/chat",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({message:text})});const data=await res.json();addMsg(data.answer||"Sin respuesta.")});
input.addEventListener("keydown",(e)=>{if(e.key==="Enter"){sendBtn.click();}});
addMsg("Hola. Pregunta sobre siembra, riego, fertilización, plagas, enfermedades, suelo o postcosecha. Menciona tu cultivo.");
'@
Write-UTF8File (Join-Path $base "static\app.js") $appjs

Write-Host "OK: proyecto creado en $base"
