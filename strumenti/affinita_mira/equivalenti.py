# Parole nuove senza equivalente nel vocabolario: Mira elenca 15 parole comuni vicine nella stessa lingua.
import json, gzip, base64, urllib.request, re, sys
from concurrent.futures import ThreadPoolExecutor
L = json.loads(gzip.decompress(base64.b64decode(open(sys.argv[1]).read())))
NOMI = {'it': 'italiano', 'en': 'inglese', 'es': 'spagnolo', 'pt': 'portoghese del Brasile', 'fr': 'francese', 'de': 'tedesco'}
def chiedi(x):
    l, w, it = x
    p = (f"Parola in {NOMI[l]}: «{w}»" + (f" (in italiano: {it})" if it else "") +
         f". Elenca 15 parole COMUNI in {NOMI[l]}, al singolare, dal significato più vicino possibile: prima sinonimi e cose simili, "
         f"poi la categoria (es. per albicocca: pesca, prugna, susina, frutto). Solo parole in {NOMI[l]}, una per riga, senza numeri né spiegazioni.")
    body = {"messages": [{"role": "user", "content": p}], "temperature": 0, "seed": 42, "max_tokens": 300,
            "chat_template_kwargs": {"enable_thinking": False}}
    url = sys.argv[2]
    for _ in range(3):
        try:
            t = json.load(urllib.request.urlopen(urllib.request.Request(url, json.dumps(body).encode(), {"Content-Type": "application/json"}), timeout=300))["choices"][0]["message"]["content"]
            t = re.sub(r"<think>.*?</think>", "", t, flags=re.S)
            return {"l": l, "w": w, "alt": [a.strip(" -*•.").strip() for a in t.splitlines() if a.strip()][:20]}
        except Exception as e:
            err = str(e)
    return {"l": l, "w": w, "alt": [], "errore": err}
with ThreadPoolExecutor(8) as ex:
    ris = list(ex.map(chiedi, L))
sys.stdout.write(base64.b64encode(gzip.compress(json.dumps(ris, ensure_ascii=False).encode(), 9)).decode())
