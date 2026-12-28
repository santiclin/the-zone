"""Русская озвучка персонажей.

Запуск: .tools/voice/env/Scripts/python.exe scripts/audio/voices.py [--stress]
Берёт реплики из Data/Dialogs.luau и Data/Traders.luau, крики из BARKS ниже, говорит их голосами
Piper (модели в .tools/voice/models, источники и лицензии в ASSETS.md) и складывает в несколько
длинных файлов art/audio/voice_*.ogg. Где какая реплика лежит, пишет в Client/VoiceLines.luau.
--stress печатает транскрипцию: по ней проверяются ударения.
--only giver_arena озвучивает одного персонажа в свой файл и меняет в VoiceLines.luau только его раздел:
пересобирать и загружать заново всех ради нового собеседника незачем.
--lost озвучивает зомбированных.
--passers озвучивает фразы прохожих в Client/PasserLines.luau.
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
}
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


def recorded(who, text):
    """Реплика голосом ElevenLabs или None, если роли он не назначен (scripts/audio/eleven.py)."""
    import eleven

    if who not in eleven.VOICES:
        return None
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", eleven.speak(eleven.VOICES[who], re.sub(r"[«»]", "", text)), "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"], check=True, capture_output=True).stdout
    return np.frombuffer(raw, np.float32).astype(np.float64)


def say(cast, text, seed, who=None):
    x = recorded(who, text) if who else None
    if x is not None:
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
    path = os.path.join(ROOT, "ReplicatedStorage/Zone/Client/VoiceLines.luau")
    with open(path, encoding="utf-8") as f:
        text = f.read()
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
            if row.startswith("\tguest_witness"):  # у Ларина голоса пока нет, он говорит текстом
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


def main():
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
