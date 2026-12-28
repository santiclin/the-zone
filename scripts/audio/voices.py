"""Русская озвучка персонажей.

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/voices.py [--stress]
Берёт реплики из Data/Dialogs.luau и Data/Traders.luau, крики из BARKS ниже, говорит их голосами
Piper (модели в .tools/voice/models, источники и лицензии в ASSETS.md) и складывает в несколько
длинных файлов art/audio/voice_*.ogg. Где какая реплика лежит, пишет в Client/VoiceLines.luau.
--stress печатает транскрипцию: по ней проверяются ударения.
--only giver_arena озвучивает одного персонажа в свой файл и меняет в VoiceLines.luau только его раздел:
пересобирать и загружать заново всех ради нового собеседника незачем.
--lost озвучивает зомбированных.
--talks озвучивает Ларина и разговоры людей между собой (Data/Chatter.luau) туда же, остальные разделы не трогает.
--mute после загрузки: разговор, у которого не принята хоть одна запись (нет id в Clips.luau), целиком идёт текстом.
--passers озвучивает фразы прохожих в Client/PasserLines.luau.
--radio озвучивает реплики финала (Data/FinaleLines.luau) в раздел radio файла VoiceLines.
--split <файл> <частей> режет готовый файл; реплики ищутся в VoiceLines и PasserLines.
--only <кто> --briefs --new озвучивает только реплики без записи, старые файлы не трогает.
--only <кто> --new --has "Крейн|Бодяг" озвучивает из разговоров и заданий только реплики без записи с этими словами.
--limit 100 режет запись на файлы не длиннее ста секунд.
--only giver_arena --briefs озвучивает реплики его заданий из Data/Briefs.luau, остальные строки раздела сохраняются.
"""
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ProcessPoolExecutor

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MODELS = os.path.join(ROOT, ".tools", "voice", "models")
OUT = os.path.join(ROOT, "art", "audio")
RATE = 44100
LIMIT = 330  # секунд в одном файле: Roblox принимает до семи минут
if "--limit" in sys.argv:  # короче файл — меньше реплик пропадёт, если модерация его не примет
    LIMIT = int(sys.argv[sys.argv.index("--limit") + 1])

# голос: модель, высота (меньше единицы ниже), темп (больше единицы медленнее), хрипотца, эхо комнаты
CAST = {
    "trader_yakov": ("dmitri", 0.87, 1.0, 0.5, 0.10),
    "trader_garrison": ("denis", 0.91, 0.92, 0.35, 0.05),
    "trader_lab": ("dmitri", 1.07, 1.02, 0.0, 0.08),
    "giver_medic": ("natasha", 0.97, 1.0, 0.0, 0.05),
    "giver_tower": ("denis", 1.07, 0.96, 0.1, 0.03),
    "giver_tavern": ("denis", 0.83, 1.05, 0.4, 0.06),
    "trader_skadovsk": ("dmitri", 0.81, 1.02, 0.6, 0.09),
    "giver_arena": ("dmitri", 0.92, 0.9, 0.7, 0.14),
    "giver_wolf": ("denis", 0.85, 1.0, 0.35, 0.0),
    "giver_mole": ("denis", 0.89, 1.0, 0.55, 0.07),
    "giver_voronin": ("denis", 0.88, 1.0, 0.35, 0.07),
    "giver_lukash": ("dmitri", 0.98, 0.98, 0.2, 0.02),
    "giver_doctor": ("dmitri", 0.9, 1.1, 0.3, 0.05),
    "choir_voice": ("denis", 0.8, 1.1, 0.0, 0.22),
}
# Как читать то, что написано знаками
ALOUD = {"Х-18": "икс восемнадцать", "Х-10": "икс десять", "Полісся": "Полисся"}
FIGHTERS = {"a": ("denis", 0.96, 0.86, 0.6, 0.0), "b": ("dmitri", 0.94, 0.84, 0.6, 0.0)}
BARKS = {
    "alert": ["Вон он! Огонь!", "Чужой! Вали его!", "Эй, ты! Стоять!", "Вижу цель!"],
    "fight": ["Обходи его!", "Прикрой, перезаряжаю!", "Не высовывайся, бродяга!", "Зажимай его, зажимай!"],
    "hurt": ["Ай!", "Ах, чёрт!", "Зацепило!", "Ранен, я ранен!"],
    "death": ["А-а-ах!", "Всё, отбегался.", "Ох, мать."],
    "lost": ["Куда он делся?", "Ушёл, гад!", "Показалось, что ли?"],
    "kill": ["Готов!", "Один есть!"],
    "calm": ["Здорово, бродяга.", "Тихо сегодня. Не нравится мне это.", "Не стой над душой.", "Береги патроны.", "Дождь опять собирается."],
}
# Зомбированные: обрывки того, что помнят. Свой файл voice_lost_*: voices.py --lost
LOST = ("dmitri", 0.74, 1.5, 0.75, 0.2)
MUTTER = {
    "alert": ["Стой. Кто идёт.", "Чужой. Чужой.", "Круглов, это ты."],
    "fight": ["Патроны. Где патроны.", "Не больно. Совсем не больно.", "Огонь. Огонь."],
    "hurt": ["Кхе.", "Холодно."],
    "death": ["Мама.", "Всё. Домой."],
    "lost": ["Ушёл. Все ушли.", "Никого. Опять никого."],
    "kill": ["Теперь тихо.", "Спи."],
    "calm": ["Озеро поёт.", "Домой. Надо домой.", "Кто выключил свет.", "Шестнадцать ноль-ноль. Связи нет.", "Маша, я скоро. Скоро."],
}
# Слова, где синтезатор ставит ударение не туда.
STRESS = {
    "потом": "пото\u0301м",
    "клинит": "клини\u0301т",
    "перезаряжаю": "перезаряжа\u0301ю",
    "падальщиком": "па\u0301дальщиком",
    "падальщики": "па\u0301дальщики",
    "длины": "длины\u0301",
    "уже": "уже\u0301",
    "закрывает глаза": "закрывает глаза\u0301",
    "чужие дела": "чужие дела\u0301",
    "вдоль стены": "вдоль стены\u0301",
    "Мать честная": "Мать честна\u0301я",
    "короче сорока": "короче сорока\u0301",
}


def luau(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return f.read()


def lines():
    """[(кто, текст)] без повторов."""
    out = []
    who = None
    for row in luau("ServerStorage/ZoneServer/Data/Dialogs.luau").split("\n"):
        m = re.match(r"\t(\w+) = \{$", row)
        if m:
            who = m.group(1)
        m = re.search(r'(?:^\t+|\{ )text = "((?:[^"\\]|\\.)*)"', row)
        if m and who and "ask(" not in row.split("text =")[0]:
            out.append((who, m.group(1)))
    for m in re.finditer(r'id = "(\w+)",\n\t\tname = .*?greeting = "([^"]*)"', luau("ServerStorage/ZoneServer/Data/Traders.luau"), re.S):
        out.append((m.group(1), m.group(2)))
    if "--briefs" in sys.argv:
        out = briefs()
    if "--has" in sys.argv:
        words = sys.argv[sys.argv.index("--has") + 1]
        out = [q for q in out + briefs() if re.search(words, q[1])]
    seen, unique = set(), []
    for item in out:
        if item not in seen and item[0] in CAST:
            seen.add(item)
            unique.append(item)
    return unique


def briefs():
    """Реплики заданий: их говорит заказчик, а благодарит тот, кому сдают."""
    quests = luau("ServerStorage/ZoneServer/Data/Quests.luau")
    owner = {}
    for block in re.split(r"\n(?:add|branch)\(\{", quests)[1:]:
        one = lambda key: (re.search(rf'\n?\t{key} = "(\w+)"', block) or [None, None])[1]
        owner[one("id")] = (one("giver"), one("receiver") or one("giver"))
    out, quest = [], None
    for row in luau("ServerStorage/ZoneServer/Data/Briefs.luau").split("\n"):
        m = re.match(r"\t(\w+) = \{$", row)
        if m:
            quest = m.group(1)
        m = re.match(r'\t\t(\w+) = "(.*)",$', row)
        if m:
            if quest == "main_refusal":  # это слова журнала, их никто не произносит
                continue
            giver, receiver = owner.get(quest, (quest, quest))
            out.append((receiver if m.group(1) in ("thanks", "next") else giver, m.group(2)))
    return out


def spoken(text):
    text = re.sub(r"[«»]", "", text).replace(" — ", ", ").replace("…", ".")
    for word, fixed in STRESS.items():
        text = re.sub(rf"\b{word}\b", fixed, text)
        text = re.sub(rf"\b{word.capitalize()}\b", fixed.capitalize(), text)
    return text


voices = {}


def model(name):
    if name not in voices:
        from piper import PiperVoice

        voices[name] = PiperVoice.load(os.path.join(MODELS, name + ".onnx"))
    return voices[name]


def clean(text):
    for written, read in ALOUD.items():
        text = text.replace(written, read)
    return re.sub(r"[«»]", "", text)


def choir(x):
    """Один голос семью: соседи чуть выше и ниже, с опозданием в сотые доли секунды."""
    out = np.zeros(len(x) + int(RATE * 0.2))
    out[: len(x)] = x
    for shift, late, loud in ((0.89, 0.021, 0.5), (0.945, 0.034, 0.42), (1.06, 0.027, 0.36), (1.12, 0.046, 0.2), (0.75, 0.012, 0.34), (1.02, 0.058, 0.25)):
        run = subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-af", f"asetrate={int(RATE * shift)},aresample={RATE},atempo={1 / shift:.5f}", "-f", "f32le", "-ac", "1", "-"],
                             input=x.astype(np.float32).tobytes(), check=True, capture_output=True).stdout
        y = np.frombuffer(run, np.float32).astype(np.float64)
        at = int(late * RATE)
        n = min(len(y), len(out) - at)
        out[at : at + n] += y[:n] * loud
    return out


def recorded(who, text):
    """Реплика голосом ElevenLabs или None, если роли он не назначен (scripts/audio/eleven.py)."""
    import eleven

    if who not in eleven.VOICES:
        return None
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", eleven.speak(eleven.VOICES[who], clean(text)), "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"], check=True, capture_output=True).stdout
    return np.frombuffer(raw, np.float32).astype(np.float64)


def say(cast, text, seed, who=None):
    x = recorded(who, text) if who else None
    if x is not None:
        if who == "choir_voice":
            x = choir(x)
        return finish(x, 0.0, cast[4], seed)
    from piper import SynthesisConfig

    name, pitch, tempo, rasp, room = cast
    v = model(name)
    chunks = [c.audio_float_array for c in v.synthesize(spoken(text), SynthesisConfig(length_scale=tempo * pitch, noise_scale=0.75, noise_w_scale=0.9))]
    gap = np.zeros(int(v.config.sample_rate * 0.16 * pitch))
    x = np.concatenate([np.concatenate([c, gap]) for c in chunks]).astype(np.float64)
    # смена высоты вместе с тембром: другой рост и другая глотка
    x = resample_poly(x, int(round(RATE / 50 / pitch)), int(round(v.config.sample_rate / 50)))
    return finish(x, rasp, room, seed)


def finish(x, rasp, room, seed):
    """Обрезать тишину, добавить хрипотцу и эхо комнаты, выровнять громкость."""
    x = sosfilt(butter(2, 75, "high", fs=RATE, output="sos"), x)
    loud = np.abs(x) > 0.02 * np.abs(x).max()
    first, last = np.argmax(loud), len(x) - np.argmax(loud[::-1])
    x = x[max(0, first - 800): last + 2600]
    x /= np.abs(x).max()
    if rasp:
        x = (1 - rasp * 0.5) * x + rasp * 0.5 * np.tanh(4 * x)
    if room:
        rng = np.random.default_rng(seed)
        n = int(RATE * 0.28)
        ir = rng.standard_normal(n) * np.exp(-np.arange(n) / (RATE * 0.06))
        ir = sosfilt(butter(1, 2600, "low", fs=RATE, output="sos"), ir)
        ir /= np.sqrt((ir**2).sum())
        x = np.concatenate([x, np.zeros(n)])
        x = x + room * 2.2 * fftconvolve(x, ir)[: len(x)]
    level = np.sqrt(np.mean(x[np.abs(x) > 0.03] ** 2))
    x = np.tanh(x / level * 0.17 * 1.1)
    edge = 300
    x[:edge] *= np.linspace(0, 1, edge)
    x[-edge:] *= np.linspace(1, 0, edge)
    return x


def encode(name, x):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".ogg")
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        sf.write(wav, x, RATE)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", path], check=True)
    print(name, f"{len(x) / RATE:.1f} с", os.path.getsize(path) // 1024, "КБ")


def pack(items, prefix):
    """items: [(ключ, звук)] -> {ключ: (файл, начало, конец)}"""
    gap = np.zeros(int(RATE * 0.35))
    where, parts, length, index = {}, [], 0, 1
    for key, x in items:
        if length and (length + len(x)) / RATE > LIMIT:
            encode(f"{prefix}{index}", np.concatenate(parts))
            index, parts, length = index + 1, [], 0
        where[key] = (f"{prefix}{index}", length / RATE, (length + len(x)) / RATE)
        parts += [x, gap]
        length += len(x) + len(gap)
    encode(f"{prefix}{index}", np.concatenate(parts))
    return where


def split(name, count):
    """Готовый файл на части name_a, name_b…: модерация оценивает файл целиком, и из-за одной реплики молчат все."""
    for book in ("VoiceLines", "PasserLines"):
        path = os.path.join(ROOT, f"ReplicatedStorage/Zone/Client/{book}.luau")
        with open(path, encoding="utf-8") as f:
            text = f.read()
        if f'"{name}"' in text:
            break
    sound, _ = sf.read(os.path.join(OUT, name + ".ogg"))
    rows = re.findall(rf'(file = "{name}", from = ([\d.]+), to = ([\d.]+))', text)
    for part, group in enumerate(np.array_split(np.arange(len(rows)), count)):
        start, end = float(rows[group[0]][1]), float(rows[group[-1]][2])
        new = f"{name}_{'abcdefgh'[part]}"
        encode(new, sound[int(start * RATE) : int(end * RATE)])
        for i in group:
            text = text.replace(rows[i][0], f'file = "{new}", from = {float(rows[i][1]) - start:.3f}, to = {float(rows[i][2]) - start:.3f}')
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def lost(text):
    """Строки z в разделе криков VoiceLines."""
    items = [(kind, i, t) for kind, group in MUTTER.items() for i, t in enumerate(group)]
    with ProcessPoolExecutor(3) as pool:
        sounds = list(pool.map(say, *zip(*[(LOST, t, i) for i, (_, _, t) in enumerate(items)])))
    where = pack([((k, i), x) for (k, i, _), x in zip(items, sounds)], "voice_lost_")
    head, tail = text.split("\n-- Крики", 1)
    tail = re.sub(r"\t\tz = .*\n", "", tail)
    for kind in MUTTER:
        row = ", ".join(f'{{ file = "{f}", from = {a:.3f}, to = {b:.3f} }}' for (k, _), (f, a, b) in where.items() if k == kind)
        tail = re.sub(rf"(\t{kind} = \{{\n\t\ta = .*\n\t\tb = .*\n)", lambda m: m.group(1) + f"\t\tz = {{ {row} }},\n", tail)
    return head + "\n-- Крики" + tail


def passers():
    """Фразы прохожих (Data/SmallTalk.luau) двумя голосами и слова Шустрого (Data/Guests.luau) -> Client/PasserLines.luau."""
    said = {}
    for part, path in (("common", "ServerStorage/ZoneServer/Data/SmallTalk.luau"), ("guest", "ServerStorage/ZoneServer/Data/Guests.luau")):
        texts = said[part] = []
        for row in luau(path).split("\n"):
            if row.startswith("\tguest_witness"):  # Ларина озвучивает --talks
                break
            if row.lstrip().startswith("--") or re.match(r"\t+(id|guest)\w* = ", row) or "require" in row:
                continue
            texts += [t for t in re.findall(r'"((?:[^"\\]|\\.)*)"', row) if re.search("[а-я]", t)]
    keys = [(v, t) for v, part in (("a", "common"), ("b", "common"), ("guest", "guest")) for t in dict.fromkeys(said[part])]
    speaker = {"a": "passer_a", "b": "passer_b", "guest": "guest_shustry"}
    with ProcessPoolExecutor(3) as pool:
        sounds = list(pool.map(say, *zip(*[(FIGHTERS["a"], t, 0, speaker[v]) for v, t in keys])))
    where = {}
    for v in speaker:  # каждый голос в своём файле: модерация смотрит их по отдельности
        where.update(pack([(k, x) for k, x in zip(keys, sounds) if k[0] == v], f"voice_passer_{v}_"))
    out = ["--!strict", "-- Создано scripts/audio/voices.py --passers, руками не править. Голос, фраза, файл и границы в секундах.",
           "local lines: { [string]: { [string]: { file: string, from: number, to: number } } } = {"]
    for v in speaker:
        out.append(f"\t{v} = {{")
        out += [f'\t\t["{t}"] = {{ file = "{f}", from = {a:.3f}, to = {b:.3f} }},' for (w, t), (f, a, b) in where.items() if w == v]
        out.append("\t},")
    out += ["}", "return lines", ""]
    with open(os.path.join(ROOT, "ReplicatedStorage/Zone/Client/PasserLines.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out))
    print("записей:", len(keys), "знаков:", sum(len(t) for _, t in keys))


def guest_lines():
    guest = luau("ServerStorage/ZoneServer/Data/Guests.luau").split("\tguest_witness = {", 1)[1].split("\n\t},", 1)[0]
    return [("witness", t) for t in re.findall(r'"((?:[^"\\]|\\.)*)"', guest) if re.search("[а-я]", t)]


def conversations():
    """Разговоры, каждый списком (голос, фраза). Первый и третий говорят голосом a, второй b.
    Разговоры с подстановкой {..} записать нельзя, они целиком идут текстом."""
    out = []
    for block in re.findall(r'\btalk\(\n\t+"\w+",\n(.*?)\n\t+\)', luau("ServerStorage/ZoneServer/Data/Chatter.luau"), re.S):
        if "{" in block:
            continue
        turn, lines = 1, []
        for text in re.findall(r'"((?:[^"\\]|\\.)*)"', block):
            m = re.match(r"(\d)\|(.+)", text)
            if m:
                turn, text = int(m.group(1)), m.group(2)
            lines.append(("talk_b" if turn == 2 else "talk_a", text))
            turn = 2 if turn == 1 else 1
        out.append(lines)
    return out


def talks():
    """(голос, фраза): слова Ларина и разговоры."""
    out = list(dict.fromkeys(guest_lines() + [q for lines in conversations() for q in lines]))
    both = {t for v, t in out if v == "talk_a"} & {t for v, t in out if v == "talk_b"}
    if both:
        print("одна фраза у обоих голосов, останется a:", both)
    return [(v, t) for v, t in out if v != "talk_b" or t not in both]


def mute():
    path = os.path.join(ROOT, "ReplicatedStorage/Zone/Client/PasserLines.luau")
    text, clips = luau(path), luau("ReplicatedStorage/Zone/Client/Clips.luau")
    row = lambda t: re.search(rf'\t\t\["{re.escape(t)}"\] = \{{ file = "(voice_passer_talk_\w+)".*\n', text)
    keep, drop = set(), set()
    for lines in conversations():
        whole = all(row(t) and row(t).group(1) + " = " in clips for _, t in lines)
        (keep if whole else drop).update(t for _, t in lines)
    print("текстом, реплик:", len(drop), "голосом:", len(keep))
    for t in drop - keep:
        if row(t):
            text = text.replace(row(t).group(0), "")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


TALKERS = {"witness": "guest_witness", "talk_a": "passer_a", "talk_b": "passer_b"}


def record_talks():
    keys = talks()
    with ProcessPoolExecutor(3) as pool:
        sounds = list(pool.map(say, *zip(*[(FIGHTERS["a"], t, 0, TALKERS[v]) for v, t in keys])))
    path = os.path.join(ROOT, "ReplicatedStorage/Zone/Client/PasserLines.luau")
    with open(path, encoding="utf-8") as f:
        text = f.read()
    for v in TALKERS:
        where = pack([(k, x) for k, x in zip(keys, sounds) if k[0] == v], f"voice_passer_{v}_")
        text = re.sub(rf"\t{v} = \{{\n.*?\n\t\}},\n", "", text, flags=re.S)
        rows = "".join(f'\t\t["{t}"] = {{ file = "{f}", from = {a:.3f}, to = {b:.3f} }},\n' for (_, t), (f, a, b) in where.items())
        text = text.replace("\n}\nreturn lines", f"\n\t{v} = {{\n{rows}\t}},\n}}\nreturn lines")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("реплик:", len(keys))


# Кто как звучит в финале: роль, файл, через рацию ли. Бродяги по очереди говорят двумя голосами.
RADIO = {"Доктор": ("giver_doctor", "doctor", True), "Бродяга": ("passer_a", "drifter", True), "О-Сознание": ("choir_voice", "choir", False), "Голос": ("choir_voice", "capsule", False)}


def over_radio(x):
    """Полоса и перегруз рации."""
    x = sosfilt(butter(3, [320, 3300], "band", fs=RATE, output="sos"), x)
    return np.tanh(2.2 * x / np.abs(x).max())


def radio_line(who, text, seed):
    role, _, over = RADIO[who]
    x = recorded("passer_b" if who == "Бродяга" and seed % 2 else role, text)
    if over:
        return finish(over_radio(x), 0.0, 0.0, seed)
    # последний из семи остаётся один, поэтому без хора
    return finish(choir(x) if who == "О-Сознание" else x, 0.0, CAST[role][4], seed)


def radio():
    said, turn = [], 0
    source = luau("ServerStorage/ZoneServer/Data/FinaleLines.luau")
    for whole in re.findall(r'"((?:[^"\\]|\\.)*)"', source):
        m = re.match(r"([^:]+): «(.*)»$", whole)
        if m:
            late = source.index(whole) > source.index("Lines.hall")  # зал с капсулами отдельным файлом
            said.append((whole, m.group(1), m.group(2), turn, "capsule" if late else RADIO[m.group(1)][1]))
            turn += m.group(1) == "Бродяга"
    with ProcessPoolExecutor(3) as pool:
        sounds = list(pool.map(radio_line, *zip(*[(w, t, n) for _, w, t, n, _ in said])))
    rows = ""
    for part in dict.fromkeys(q[4] for q in said):
        where = pack([(q[0], x) for q, x in zip(said, sounds) if q[4] == part], f"voice_radio_{part}_")
        rows += "".join(f'\t\t["{t}"] = {{ file = "{f}", from = {a:.3f}, to = {b:.3f} }},\n' for t, (f, a, b) in where.items())
    path = os.path.join(ROOT, "ReplicatedStorage/Zone/Client/VoiceLines.luau")
    with open(path, encoding="utf-8") as f:
        text = re.sub(r"\tradio = \{\n.*?\n\t\},\n", "", f.read(), flags=re.S)
    head, tail = text.split("\n}\n-- Крики", 1)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(head + "\n\tradio = {\n" + rows + "\t},\n}\n-- Крики" + tail)
    print("реплик:", len(said), "знаков:", sum(len(q[2]) for q in said))


def main():
    if "--radio" in sys.argv:
        radio()
        return
    if "--mute" in sys.argv:
        mute()
        return
    if "--talks" in sys.argv:
        record_talks()
        return
    if "--split" in sys.argv:  # --split <файл без .ogg> <частей>
        at = sys.argv.index("--split")
        split(sys.argv[at + 1], int(sys.argv[at + 2]))
        return
    if "--passers" in sys.argv:
        passers()
        return
    talk = lines()
    if "--stress" in sys.argv:
        for who, text in talk + [("trader_yakov", t) for group in BARKS.values() for t in group]:
            print(text, "\n   ", " | ".join("".join(p) for p in model("denis").phonemize(spoken(text))))
        return
    if "--lost" in sys.argv:
        path = os.path.join(ROOT, "ReplicatedStorage/Zone/Client/VoiceLines.luau")
        with open(path, encoding="utf-8") as f:
            text = lost(f.read())
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        return
    if "--only" in sys.argv:
        only = sys.argv[sys.argv.index("--only") + 1]
        mine = [q for q in talk if q[0] == only]
        suffix = "_quest_" if "--briefs" in sys.argv else "_"
        if "--new" in sys.argv:  # только реплики без записи, в новый файл voice_<кто>_new_<n>
            path = os.path.join(ROOT, "ReplicatedStorage/Zone/Client/VoiceLines.luau")
            with open(path, encoding="utf-8") as f:
                text = f.read()
            section = re.search(rf"\t{only} = \{{\n(.*?)\n\t\}},\n", text, re.S)
            mine = [q for q in mine if f'["{q[1]}"]' not in section.group(1)]
            done = {int(n) for n in re.findall(rf"voice_{only}_new_(\d+)_", section.group(1))}
            with ProcessPoolExecutor(3) as pool:
                sounds = list(pool.map(say, *zip(*[(CAST[only], t, i, only) for i, (_, t) in enumerate(mine)])))
            where = pack(list(zip(mine, sounds)), f"voice_{only}_new_{max(done, default=0) + 1}_")
            rows = "".join(f'\n\t\t["{t}"] = {{ file = "{f}", from = {a:.3f}, to = {b:.3f} }},' for (_, t), (f, a, b) in where.items())
            with open(path, "w", encoding="utf-8", newline="\n") as f:
                f.write(text[: section.end(1)] + rows + text[section.end(1) :])
            print("новых реплик:", len(mine))
            return
        with ProcessPoolExecutor(3) as pool:
            sounds = list(pool.map(say, *zip(*[(CAST[only], text, i, only) for i, (_, text) in enumerate(mine)])))
        rows = [f'\t\t["{text}"] = {{ file = "{f}", from = {a:.3f}, to = {b:.3f} }},\n' for (_, text), (f, a, b) in pack(list(zip(mine, sounds)), f"voice_{only}{suffix}").items()]
        path = os.path.join(ROOT, "ReplicatedStorage/Zone/Client/VoiceLines.luau")
        with open(path, encoding="utf-8") as f:
            text = f.read()
        if "--briefs" in sys.argv:  # к репликам разговора добавляются реплики заданий
            old = re.search(rf"\t{only} = \{{\n(.*?)\n\t\}},\n", text, re.S)
            kept = [r + "\n" for r in (old.group(1).split("\n") if old else []) if "_quest_" not in r]
            rows = kept + rows
        text = re.sub(rf"\t{only} = \{{\n.*?\n\t\}},\n", "", text, flags=re.S)
        head, tail = text.split("\n}\n-- Крики", 1)
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(head + f"\n\t{only} = {{\n" + "".join(rows) + "\t},\n}\n-- Крики" + tail)
        print("реплик:", len(mine))
        return
    shouts = [(kind, v, i, text) for kind, group in BARKS.items() for i, text in enumerate(group) for v in FIGHTERS]
    jobs = [(CAST[who], text, i, who) for i, (who, text) in enumerate(talk)] + [(FIGHTERS[v], text, 0, None) for _, v, _, text in shouts]
    with ProcessPoolExecutor(4) as pool:
        sounds = list(pool.map(say, *zip(*jobs)))
    spoke = pack(list(zip(talk, sounds)), "voice_talk_")
    cries = pack([((kind, v, i), x) for (kind, v, i, _), x in zip(shouts, sounds[len(talk):])], "voice_fight_")
    out = [
        "--!strict",
        "-- Создано scripts/audio/voices.py, руками не править. Файл, начало и конец реплики в секундах.",
        "export type Clip = { file: string, from: number, to: number }",
        "local talk: { [string]: { [string]: Clip } } = {",
    ]
    for who in CAST:
        out.append(f"\t{who} = {{")
        for (w, text), (f, a, b) in spoke.items():
            if w == who:
                out.append(f'\t\t["{text}"] = {{ file = "{f}", from = {a:.3f}, to = {b:.3f} }},')
        out.append("\t},")
    out += ["}", "-- Крики бойцов: вид, голос, варианты.", "local barks: { [string]: { [string]: { Clip } } } = {"]
    for kind in BARKS:
        out.append(f"\t{kind} = {{")
        for v in FIGHTERS:
            row = ", ".join(f'{{ file = "{f}", from = {a:.3f}, to = {b:.3f} }}' for (k, w, _), (f, a, b) in cries.items() if k == kind and w == v)
            out.append(f"\t\t{v} = {{ {row} }},")
        out.append("\t},")
    out += ["}", "return { talk = talk, barks = barks }", ""]
    with open(os.path.join(ROOT, "ReplicatedStorage/Zone/Client/VoiceLines.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write(lost("\n".join(out)))
    print("реплик:", len(talk), "криков:", len(cries))


if __name__ == "__main__":
    main()
