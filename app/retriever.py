import math, re
from collections import Counter, defaultdict

SPANISH_STOPWORDS = {
    "de","la","que","el","en","y","a","los","del","se","las","por","un","para","con","no","una","su","al",
    "lo","como","más","pero","sus","le","ya","o","fue","ha","sí","porque","esta","son","entre","cuando","muy",
    "sin","sobre","también","me","hasta","hay","donde","quien","desde","todo","nos","durante","todos","uno",
    "les","ni","contra","otros","ese","eso","ante","ellos","e","esto"," mí","antes","algunos","qué","unos",
    "yo","otro","otras","otra","él","tanto","esa","estos","mucho","quienes","nada","muchos","cual","poco","ella",
    "estar","estas","algunas","algo","nosotros","mi","mis","tú","te","ti","tu","tus","ellas","nosotras","vosotros",
    "vosotras","os","mío","mía","míos","mías","tuyo","tuya","tuyos","tuyas","suyo","suya","suyos","suyas","nuestro",
    "nuestra","nuestros","nuestras","vuestro","vuestra","vuestros","vuestras","esos","esas","estoy","estás","está",
    "estamos","estáis","están","esté","estés","estemos","estéis","estén","estaré","estarás","estará","estaremos",
    "estaréis","estarán","estaba","estabas","estábamos","estabais","estaban","estuve","estuviste","estuvo","estuvimos",
    "estuvisteis","estuvieron","estuviera","estuvieras","estuviéramos","estuvierais","estuvieran","estuviese",
    "estuvieses","estuviésemos","estuvieseis","estuviesen","estando","estado","estada","estados","estadas","estad"
}

def tokenize(text):
    text = text.lower()
    text = re.sub(r"[^a-záéíóúñü0-9\s]", " ", text)
    toks = [t for t in text.split() if t not in SPANISH_STOPWORDS and len(t) > 2]
    return toks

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
        if not a or not b:
            return 0.0
        dot = sum(a.get(k, 0.0) * b.get(k, 0.0) for k in set(a) | set(b))
        na = math.sqrt(sum(v*v for v in a.values()))
        nb = math.sqrt(sum(v*v for v in b.values()))
        if na == 0 or nb == 0:
            return 0.0
        return dot / (na * nb)

    def query(self, text):
        q_tokens = tokenize(text)
        q_vec = self.vectorize(q_tokens)
        best_score = -1.0
        best_idx = -1
        for i, toks in enumerate(self.doc_tokens):
            d_vec = self.vectorize(toks)
            s = self.cosine(q_vec, d_vec)
            if s > best_score:
                best_score = s
                best_idx = i
        best_doc = self.documents[best_idx] if best_idx >= 0 else ""
        return best_doc, float(best_score), best_idx
