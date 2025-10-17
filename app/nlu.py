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
        for kw in kws:
            if kw in t:
                return intent
    return None

def respond_to_intent(intent: str, text: str) -> str:
    t = normalize(text)
    cultivos = ["maíz","frijol","arroz","yuca","café","plátano","banano","papa","tomate","cebolla","cacao"]
    cultivo_mencionado = next((c for c in cultivos if c in t), None)

    if intent == "greeting":
        return "Hola. Pregunta sobre siembra, riego, fertilización, plagas o suelo. Puedes mencionar el cultivo."

    if intent == "siembra":
        base = "Regla general: semilla sana, suelo con buen drenaje, pH 5.5–7.0, materia orgánica ≥2%. Desinfecta bandejas y herramientas."
        if cultivo_mencionado == "maíz":
            return base + " Para maíz: distancia 70–80 cm entre surcos y 20–25 cm entre plantas; profundidad 3–5 cm."
        if cultivo_mencionado == "frijol":
            return base + " Para frijol: distancia 50–60 cm entre surcos y 10–15 cm entre plantas; tutorado en variedades trepadoras."
        if cultivo_mencionado == "tomate":
            return base + " Para tomate: almácigo 25–30 días, trasplante con 4–5 hojas; distancia 1.2–1.5 m entre hileras y 30–40 cm entre plantas."
        return base

    if intent == "riego":
        return "Riego: mantener humedad sin encharcar. En suelos francos, lámina ligera y frecuente; en arcillosos, riegos más espaciados; en arenosos, riegos más frecuentes. Goteo reduce enfermedad foliar. Regar temprano o tarde."

    if intent == "fertilizacion":
        return "Fertilización básica: aplicar compost maduro 2–5 t/ha o 0.5–1 kg/m² antes de sembrar. N-P-K inicial balanceado (p.ej. 10-30-10 al trasplante) y luego N-K en crecimiento. Ajustar con análisis de suelo. Cal dolomítica si pH < 5.5."

    if intent == "plagas":
        return "Manejo integrado: monitoreo semanal, trampas amarillas para mosca blanca/trips, liberación de benéficos si es posible, retirar hojas muy infestadas, jabón potásico o aceite agrícola en ataques leves. Rotar modos de acción si usa químicos."

    if intent == "enfermedades":
        return "Prevención de enfermedades: ventilación, riego por la mañana, evitar mojar follaje, desinfectar herramientas. Remover focos. Fungicidas biológicos (Trichoderma, Bacillus) como preventivos; usar químicos solo si es necesario y rotando ingredientes."

    if intent == "suelo":
        return "Suelo saludable: pH ideal 6–6.8 para la mayoría de hortalizas; incorporar composta y abonos verdes; evitar compactación; hacer curvas de nivel en ladera; añadir cal si el pH es bajo; mejorar drenaje con camas elevadas."

    if intent == "postcosecha":
        return "Postcosecha: cosechar en horas frescas, evitar golpes, clasificar por tamaño/calidad, curar tubérculos, ventilar, almacenar seco, fresco y limpio."

    if intent == "seguridad":
        return "Seguridad: leer etiqueta, usar guantes, gafas y mascarilla al aplicar plaguicidas; no comer/fumar; preparar mezcla en sombra; triple lavado de envases; mantener fuera del alcance de niños y animales."

    return "No identifiqué la intención. Intenta con: siembra, riego, fertilización, plagas, enfermedades, suelo, postcosecha o seguridad."
