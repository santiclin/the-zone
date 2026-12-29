"""Крики бандитов (фракция Scavengers) и страж бара «Перекрёсток»: из записей ElevenLabs в файлы игры.

Записи сделаны моделью eleven_v4 и лежат в art/audio/raw (в git не входят). Здесь у каждой фразы
её место в записи. Скрипт режет, ровняет громкость и пишет art/audio/voice_*.ogg
и ReplicatedStorage/Zone/Client/BanditLines.luau. Нужны numpy и ffmpeg:
  /Applications/Blender.app/Contents/Resources/5.3/python/bin/python3.13 scripts/audio/bandits.py
Фразы с бранью собраны в отдельный файл voice_bandit_rough: модерация оценивает файл целиком.
"""
import os
import subprocess

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "art", "audio")
RATE = 44100
GAP = 0.35

# голос: id в ElevenLabs
VOICES = {
    "s1": "Ga0Zjw9ZBbevb3wIda0V",  # David Zhelezny: хриплый старший, говорит по фене
    "s2": "JGgwrjLxIJIJmHRAjdVN",  # Viktor Sever: низкий, здоровяк
    "s3": "v51ymEttSm5ZPov6wHYz",  # Andrew: молодой, гопник
    "guard": "GquPFn9xormgmHaJ2KdN",  # Geremy: страж у входа в бар
}
# (вид, запись, начало, конец, фраза); вид с «!» идёт в отдельный файл с бранью
LINES = {
    "s1": [
        ("alert", "s1", 0.16, 2.16, "Э, фраер! А ну стоять!"),
        ("alert", "s1", 3.60, 5.46, "Шухер, братва! Чужой!"),
        ("alert", "s1", 6.79, 8.44, "Вали его, пока не опомнился!"),
        ("fight", "s1", 9.60, 11.44, "Обходи эту шелупонь!"),
        ("fight", "s1", 12.00, 14.08, "Сбоку, сбоку заходи!"),
        ("fight", "s1", 14.72, 16.68, "Дави его, чего встали!"),
        ("fight", "s1", 17.19, 19.12, "Прикрой, я пустой!"),
        ("hurt", "s1", 19.81, 22.04, "А-ай! Маслину поймал!"),
        ("hurt", "s1", 22.72, 24.40, "Зацепил, гад!"),
        ("hurt", "s1", 25.04, 27.12, "Ох, бок прострелил!"),
        ("hurt!", "s1", 49.28, 51.92, "Бляяяя! Я маслину поймал!"),
        ("death", "s1", 27.75, 30.20, "Всё, братва... отгулял."),
        ("death", "s1", 31.10, 32.16, "Амба..."),
        ("lost", "s1", 32.72, 34.84, "Куда делся этот фраер?"),
        ("lost", "s1", 35.36, 38.08, "Затихарился, крыса. Ищите!"),
        ("kill", "s1_kill", 0.22, 1.52, "Готов, фраер!"),
        ("kill", "s1_kill", 3.76, 5.68, "Отбегался!"),
        ("calm", "s1", 38.80, 42.41, "Скучно, братва. Хоть бы лох какой прошёл."),
        ("calm", "s1", 42.56, 46.00, "Кто мою тушёнку взял? Лучше сам признайся."),
        ("calm", "s1", 46.16, 49.05, "Дождь этот... Все кости ломит."),
    ],
    "s2": [
        ("alert", "s2", 0.16, 2.16, "Опа! Гляди, кто пришёл!"),
        ("alert", "s2", 3.67, 5.80, "Слышь, ты! Стволы на землю!"),
        ("alert", "s2", 7.04, 9.24, "Пацаны, у нас гости! Мочи!"),
        ("fight", "s2", 10.72, 12.76, "Обходи эту шелупонь, обходи!"),
        ("fight", "s2", 14.16, 15.64, "Не давай ему высунуться!"),
        ("fight", "s2", 17.12, 19.08, "Ща я тебя достану, бродяга!"),
        ("fight", "s2", 20.48, 22.60, "Маслят подкиньте, пустой я!"),
        ("hurt", "s2", 24.00, 26.00, "Маслину поймал, пацаны!"),
        ("hurt", "s2", 27.28, 28.56, "Ах ты, гнида!"),
        ("hurt", "s2", 30.00, 31.80, "Дырявый я, дырявый!"),
        ("hurt!", "s2", 58.80, 61.60, "Бляяяя! Я маслину поймал!"),
        ("death", "s2", 33.27, 35.68, "Мамке... не говорите."),
        ("death", "s2", 36.45, 38.24, "Приплыли..."),
        ("lost", "s2", 39.60, 41.68, "Слился, гад. Ну ничего."),
        ("lost", "s2", 43.12, 45.20, "Да где он? Только что тут был!"),
        ("kill", "s2_kill", 0.30, 2.04, "Минус один, пацаны!"),
        ("kill", "s2_kill", 3.52, 6.24, "Лежи, бродяга, не простудись."),
        ("calm", "s2", 46.55, 48.32, "Слышь, займи до пятницы."),
        ("calm", "s2", 49.80, 52.72, "Опять мне на шухере стоять. Нашли крайнего."),
        ("calm", "s2", 54.00, 57.44, "Хабар поделим, и на Большую землю. Хватит с меня."),
    ],
    "s3": [
        ("alert", "s3", 0.08, 1.72, "Э, ты с какого района?"),
        ("alert", "s3", 3.48, 5.68, "Атас, пацаны! У него ствол!"),
        ("alert", "s3", 6.88, 9.00, "О, лошара идёт! Щипай его!"),
        ("fight", "s3", 10.08, 11.88, "Обходи, обходи эту шелупонь!"),
        ("fight", "s3", 12.96, 14.92, "Я слева, ты справа! Погнали!"),
        ("fight", "s3", 16.00, 18.36, "Чё ты прячешься? Выходи, побазарим!"),
        ("fight", "s3", 19.67, 21.12, "Заклинило, прикройте!"),
        ("hurt", "s3", 22.16, 24.04, "Ай-ай-ай! Маслину поймал!"),
        ("hurt", "s3", 25.14, 26.36, "Больно же, ты чё!"),
        ("hurt", "s3", 27.49, 30.40, "Кровь... Пацаны, у меня кровь!"),
        ("hurt!", "s3", 48.75, 51.12, "Бляяяя! Я маслину поймал!"),
        ("death", "s3", 30.71, 32.97, "Пацаны... я всё."),
        ("death", "s3", 33.10, 35.12, "За что..."),
        ("lost", "s3", 35.44, 37.05, "Э, а где он?"),
        ("lost!", "s3", 37.60, 40.09, "Зассал и смылся. Бывает."),
        ("kill", "s3_kill", 0.14, 2.44, "Чё, допрыгался?"),
        ("kill", "s3_kill", 4.07, 5.68, "Видали, как я его?"),
        ("calm", "s3", 40.24, 42.00, "Семки есть у кого?"),
        ("calm", "s3", 42.32, 45.88, "Прикинь, вчера в болоте кроссовок утопил. Новый!"),
        ("calm", "s3", 45.99, 48.28, "Тихо чё-то. Аж скучно."),
    ],
}
GUARD = ("guard_b", 0.08, 2.56, "Проходи, не задерживайся")
KINDS = ("alert", "fight", "hurt", "death", "lost", "kill", "calm")


def load(name, cache={}):
    if name not in cache:
        raw = subprocess.run(
            ["ffmpeg", "-loglevel", "error", "-i", os.path.join(OUT, "raw", name + ".mp3"), "-af", "highpass=f=75", "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
            check=True, capture_output=True,
        ).stdout
        cache[name] = np.frombuffer(raw, np.float32).astype(float)
    return cache[name]


def cut(name, start, end):
    """Кусок записи без тишины по краям, с ровной громкостью."""
    x = load(name)
    x = x[max(0, int((start - 0.06) * RATE)) : int((end + 0.12) * RATE)].copy()
    loud = np.abs(x) > 0.025 * np.abs(x).max()
    first, last = np.argmax(loud), len(x) - np.argmax(loud[::-1])
    x = x[max(0, first - 400) : last + 2200]
    x /= np.abs(x).max()
    level = np.sqrt(np.mean(x[np.abs(x) > 0.03] ** 2))
    x = np.tanh(x / level * 0.19)
    x[:300] *= np.linspace(0, 1, 300)
    x[-1500:] *= np.linspace(1, 0, 1500)
    return x


def encode(name, parts):
    x = np.concatenate([p for part in parts for p in (part, np.zeros(int(GAP * RATE)))])
    path = os.path.join(OUT, name + ".ogg")
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", path],
        check=True, input=x.astype(np.float32).tobytes(),
    )
    print(name, f"{len(x) / RATE:.1f} с", os.path.getsize(path) // 1024, "КБ")


def main():
    files, clips = {}, {kind: {voice: [] for voice in LINES} for kind in KINDS}

    def put(file, x):
        parts = files.setdefault(file, [])
        start = sum(len(p) / RATE + GAP for p in parts)
        parts.append(x)
        return f'file = "{file}", from = {start:.3f}, to = {start + len(x) / RATE:.3f}'

    for voice, lines in LINES.items():
        for kind, name, start, end, text in lines:
            file = "voice_bandit_rough" if kind.endswith("!") else f"voice_bandit_{voice[1]}"
            clips[kind.rstrip("!")][voice].append((put(file, cut(name, start, end)), text))
    guard = put("voice_bar_guard", cut(*GUARD[:3]))
    for file, parts in files.items():
        encode(file, parts)

    out = [
        "--!strict",
        "-- Создано scripts/audio/bandits.py, руками не править. Крики бандитов по видам и голосам, фраза стража бара.",
        "export type Clip = { file: string, from: number, to: number }",
        "local barks: { [string]: { [string]: { Clip } } } = {",
    ]
    for kind in KINDS:
        out.append(f"\t{kind} = {{")
        for voice, rows in clips[kind].items():
            out.append(f"\t\t{voice} = {{")
            out += [f"\t\t\t{{ {row} }}, -- {text}" for row, text in rows]
            out.append("\t\t},")
        out.append("\t},")
    out += [
        "}",
        "local guard: { [string]: Clip } = {",
        f'\t["{GUARD[3]}"] = {{ {guard} }},',
        "}",
        "return { barks = barks, guard = guard }",
        "",
    ]
    with open(os.path.join(ROOT, "ReplicatedStorage/Zone/Client/BanditLines.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out))


main()
