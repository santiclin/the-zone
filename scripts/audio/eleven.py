"""Голоса ElevenLabs для главных ролей. Ключ владелец кладёт сам: файл .tools/eleven.key (в git не попадает) или переменная ELEVENLABS_API_KEY.

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/eleven.py <команда>
  left                       сколько знаков осталось в месяце
  find <роль>                подходящие русские голоса из библиотеки ElevenLabs (бесплатно)
  try <роль> <id> [<id>..]   одна пробная реплика каждым голосом -> art/audio/casting/<роль>_<n>.mp3
  cost [<роль>..]            сколько знаков уйдёт на озвучку ролей, без запросов
Выбранный голос записывается в VOICES. После этого voices.py --only <роль> и intro.py берут его сами.
Каждая реплика хранится в .tools/voice/eleven, повторный запуск знаков не тратит.
Наружу уходит только текст реплики."""
import hashlib
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
KEY = os.path.join(ROOT, ".tools", "eleven.key")
CACHE = os.path.join(ROOT, ".tools", "voice", "eleven")
API = "https://api.elevenlabs.io"
MODEL = "eleven_multilingual_v2"
# роль -> (id голоса, устойчивость, похожесть, манера, скорость). Пусто: роль говорит голосом Piper
VOICES = {
    "trader_yakov": ("U2swAVvmpE98PJAkPUMP", 0.42, 0.8, 0.35, 1.0),  # Willy Lübke – Rough & Bold, выбрал владелец
    "giver_wolf": ("Md2pr26aPP0ssVmChwx5", 0.5, 0.8, 0.25, 1.0),  # Nick – Russian male, спокойный и низкий
    "giver_tower": ("s0DPr6jqEkdIvCvmnlE6", 0.42, 0.8, 0.35, 1.03),  # Pavel – Friendly and Natural
}
ROLES = {
    "trader_yakov": dict(gender="male", age="old", ask=["gravelly hoarse", "grumpy", "raspy old"], line="Короче, Меченый. Я тебя спас и в благородство играть не буду. Выполнишь для меня пару заданий, и мы в расчёте."),
    "giver_wolf": dict(gender="male", age="middle_aged", ask=["deep calm", "confident low", "serious"], line="Меченый? Наслышан. Я Волк, присматриваю тут за порядком. На ногах стоишь, уже хорошо."),
    "giver_tower": dict(gender="male", age="middle_aged", ask=["conversational", "radio", "friendly"], line="Приём, приём. А, это ты. Поднимайся, тут эфир интереснее, чем внизу."),
}


def key():
    value = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if not value and os.path.exists(KEY):
        with open(KEY, encoding="utf-8-sig") as f:
            value = f.read().strip()
    if not value:
        sys.exit("нет ключа: положите его в .tools/eleven.key")
    return value


def call(path, body=None, **query):
    url = API + path + ("?" + urllib.parse.urlencode(query) if query else "")
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data, {"xi-api-key": key(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=90) as r:
            return r.read()
    except urllib.error.HTTPError as e:
        raise SystemExit(f"ElevenLabs {e.code}: {e.read().decode(errors='replace')[:400]}")


def speak(voice, text):
    """Путь к mp3 с репликой. voice — строка VOICES."""
    ident, stable, close, style, speed = voice
    body = {
        "text": text,
        "model_id": MODEL,
        "voice_settings": {"stability": stable, "similarity_boost": close, "style": style, "use_speaker_boost": True, "speed": speed},
    }
    name = hashlib.sha256((ident + json.dumps(body, ensure_ascii=False, sort_keys=True)).encode()).hexdigest()[:24]
    path = os.path.join(CACHE, name + ".mp3")
    if not os.path.exists(path):
        os.makedirs(CACHE, exist_ok=True)
        sound = call(f"/v1/text-to-speech/{ident}", body, output_format="mp3_44100_128")
        with open(path + ".part", "wb") as f:
            f.write(sound)
        os.replace(path + ".part", path)
    return path


def left():
    q = json.loads(call("/v1/user/subscription"))
    return q["character_limit"] - q["character_count"]


def find(role):
    r, seen = ROLES[role], set()
    for ask in r["ask"]:
        found = json.loads(call("/v1/shared-voices", language="ru", gender=r["gender"], age=r["age"], search=ask, page_size=8))["voices"]
        for v in found or []:
            if v["voice_id"] not in seen:
                seen.add(v["voice_id"])
                print(v["voice_id"], "|", v["name"], "|", v.get("descriptive"), "|", v.get("use_case"), "|", (v.get("description") or "").replace("\n", " ")[:140])


def cost(roles):
    sys.path.insert(0, os.path.dirname(__file__))
    import intro
    import voices

    total = 0
    for role in roles or ROLES:
        n = len({t for w, t in voices.lines() + voices.briefs() if w == role})
        chars = sum(len(t) for t in {t for w, t in voices.lines() + voices.briefs() if w == role})
        total += chars
        print(role, "реплик", n, "знаков", chars)
    chars = sum(len(t) for _, t in intro.ROAD + intro.HAUL)
    print("вступление: знаков", chars, "\nвсего", total + chars)


def main():
    what, rest = sys.argv[1], sys.argv[2:]
    if what == "left":
        print("осталось знаков:", left())
    elif what == "find":
        find(rest[0])
    elif what == "cost":
        cost(rest)
    elif what == "try":
        out = os.path.join(ROOT, "art", "audio", "casting")
        os.makedirs(out, exist_ok=True)
        for i, ident in enumerate(rest[1:], 1):
            with open(speak((ident, 0.42, 0.8, 0.35, 1.0), ROLES[rest[0]]["line"]), "rb") as f, open(os.path.join(out, f"{rest[0]}_{i}.mp3"), "wb") as g:
                g.write(f.read())
            print(rest[0], i, ident)


if __name__ == "__main__":
    main()
