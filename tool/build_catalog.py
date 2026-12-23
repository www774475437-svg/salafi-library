"""Runs on GitHub before every build: makes assets/data/catalog.json, the list
of the scholars' books in «تراث» (turath.io) with each book's name, pages,
volumes and section. The texts themselves are read from «تراث» inside the app
(page by page online, or the whole book downloaded for offline reading).

If «تراث» cannot be reached, the catalog already in the repository is kept."""
import json
import sys
import threading
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

OUT = Path("assets/data/catalog.json")
UA = {"User-Agent": "salafi-library-catalog/1.0"}

# key, full name, short name, honorific, death (Hijri, None = alive),
# turath author id (None = find by name), words to find the author by name
SCHOLARS = [
    ("ibn-taymiyya", "شيخ الإسلام ابن تيمية", "ابن تيمية", "رَحِمَهُ الله", 728, 54, ["ابن تيمية"]),
    ("ibn-alqayyim", "الإمام ابن قيم الجوزية", "ابن القيم", "رَحِمَهُ الله", 751, 14, ["ابن القيم", "ابن قيم"]),
    ("ibn-rajab", "الحافظ ابن رجب الحنبلي", "ابن رجب", "رَحِمَهُ الله", 795, 184, ["ابن رجب"]),
    ("ibn-baz", "الشيخ عبد العزيز بن باز", "ابن باز", "رَحِمَهُ الله", 1420, 67, ["ابن باز"]),
    ("albani", "الشيخ محمد ناصر الدين الألباني", "الألباني", "رَحِمَهُ الله", 1420, 414, ["الألباني"]),
    ("ibn-uthaymeen", "الشيخ محمد بن صالح العثيمين", "ابن عثيمين", "رَحِمَهُ الله", 1421, 57, ["ابن عثيمين", "العثيمين"]),
    ("alwadii", "الشيخ مقبل بن هادي الوادعي", "مقبل الوادعي", "رَحِمَهُ الله", 1422, None, ["الوادعي", "مقبل بن هادي"]),
    ("alfawzan", "الشيخ صالح بن فوزان الفوزان", "صالح الفوزان", "حفظه الله", None, 62, ["الفوزان"]),
    # added in December 2026: read from «تراث» until they are put in the stores
    ("ahmad", "الإمام أحمد بن حنبل", "الإمام أحمد", "رَحِمَهُ الله", 241, 220, ["أحمد بن حنبل"]),
    ("ajurri", "الإمام أبو بكر الآجري", "الآجري", "رَحِمَهُ الله", 360, 264, ["الآجري"]),
    ("ibn-abdilbarr", "الحافظ ابن عبد البر", "ابن عبد البر", "رَحِمَهُ الله", 463, 76, ["ابن عبد البر"]),
    ("ibn-qudama", "الإمام ابن قدامة المقدسي", "ابن قدامة", "رَحِمَهُ الله", 620, 474, ["ابن قدامة"]),
    ("ibn-abdilhadi", "الحافظ ابن عبد الهادي", "ابن عبد الهادي", "رَحِمَهُ الله", 744, 79, ["ابن عبد الهادي"]),
    ("dhahabi", "الحافظ شمس الدين الذهبي", "الذهبي", "رَحِمَهُ الله", 748, 362, ["الذهبي"]),
    ("ibn-kathir", "الحافظ ابن كثير", "ابن كثير", "رَحِمَهُ الله", 774, 3, ["ابن كثير"]),
    ("ibn-abilizz", "ابن أبي العز الحنفي", "ابن أبي العز", "رَحِمَهُ الله", 792, 170, ["ابن أبي العز"]),
    ("sanani", "الأمير محمد بن إسماعيل الصنعاني", "الصنعاني", "رَحِمَهُ الله", 1182, 141, ["الصنعاني"]),
    ("ibn-abdilwahhab", "شيخ الإسلام محمد بن عبد الوهاب", "محمد بن عبد الوهاب", "رَحِمَهُ الله", 1206, 152, ["محمد بن عبد الوهاب"]),
    ("shawkani", "الإمام محمد بن علي الشوكاني", "الشوكاني", "رَحِمَهُ الله", 1250, 100, ["الشوكاني"]),
    ("abdurrahman-hasan", "الشيخ عبد الرحمن بن حسن آل الشيخ", "عبد الرحمن بن حسن", "رَحِمَهُ الله", 1285, 172, ["عبد الرحمن بن حسن"]),
    ("ibn-sahman", "الشيخ سليمان بن سحمان", "ابن سحمان", "رَحِمَهُ الله", 1349, 554, ["سحمان"]),
    ("saadi", "الشيخ عبد الرحمن بن ناصر السعدي", "السعدي", "رَحِمَهُ الله", 1376, 128, ["السعدي"]),
    ("hakami", "الشيخ حافظ بن أحمد الحكمي", "حافظ الحكمي", "رَحِمَهُ الله", 1377, 168, ["حكمي"]),
    ("muallimi", "الشيخ عبد الرحمن المعلمي اليماني", "المعلمي", "رَحِمَهُ الله", 1386, 178, ["المعلمي"]),
    ("ibn-ibrahim", "الشيخ محمد بن إبراهيم آل الشيخ", "محمد بن إبراهيم", "رَحِمَهُ الله", 1389, 591, ["محمد بن إبراهيم آل الشيخ"]),
    ("shinqiti", "الشيخ محمد الأمين الشنقيطي", "الشنقيطي", "رَحِمَهُ الله", 1393, 114, ["الأمين الشنقيطي"]),
    ("tuwaijri", "الشيخ حمود بن عبد الله التويجري", "حمود التويجري", "رَحِمَهُ الله", 1413, 1077, ["حمود بن عبد الله التويجري"]),
    ("jami", "الشيخ محمد أمان الجامي", "محمد أمان الجامي", "رَحِمَهُ الله", 1415, 69, ["الجامي"]),
    ("afifi", "الشيخ عبد الرزاق عفيفي", "عبد الرزاق عفيفي", "رَحِمَهُ الله", 1415, 158, ["عبد الرزاق عفيفي"]),
    ("hammad", "الشيخ حماد الأنصاري", "حماد الأنصاري", "رَحِمَهُ الله", 1418, 597, ["حماد الأنصاري"]),
    ("abbad", "الشيخ عبد المحسن العباد", "عبد المحسن العباد", "حفظه الله", None, 185, ["العباد"]),
    ("rajhi", "الشيخ عبد العزيز الراجحي", "عبد العزيز الراجحي", "حفظه الله", None, 63, ["الراجحي"]),
    ("salih-alshaykh", "الشيخ صالح آل الشيخ", "صالح آل الشيخ", "حفظه الله", None, 61, ["صالح آل الشيخ"]),
    ("badr", "الشيخ عبد الرزاق البدر", "عبد الرزاق البدر", "حفظه الله", None, 936, ["عبد الرزاق بن عبد المحسن البدر"]),
    ("hajuri", "الشيخ يحيى بن علي الحجوري", "يحيى الحجوري", "حفظه الله", None, 3171, ["الحجوري"]),
]


LAJNA = [8381, 21772]  # the books of author 147 in «تراث»

# key, name, short name, book numbers in «تراث»
COLLECTIONS = [
    ("kutub-sitta", "الكتب الستة", "الكتب الستة", [
        1681,    # صحيح البخاري - ط السلطانية
        1727,    # صحيح مسلم - ت عبد الباقي
        117359,  # سنن أبي داود - ت الأرنؤوط
        7895,    # سنن الترمذي - ت بشار
        1339,    # سنن النسائي - ط الرسالة
        98138,   # سنن ابن ماجه - ت الأرنؤوط
    ]),
    ("tafasir", "التفاسير", "التفاسير", [
        42,     # تفسير السعدي
        8473,   # تفسير ابن كثير - ت السلامة
        18102,  # المختصر في تفسير القرآن الكريم
        1407,   # التفسير الميسر
        7798,   # تفسير الطبري - ت التركي
        41,     # تفسير البغوي - طيبة
        20766,  # أضواء البيان - ط عطاءات العلم
        10088,  # أيسر التفاسير للجزائري
        23623,  # فتح القدير للشوكاني
        23619,  # زاد المسير لابن الجوزي
        8658,   # تفسير ابن أبي حاتم
    ]),
    # the early books of the creed of the Salaf, oldest first
    ("kutub-sunna", "كتب السنة والاعتقاد", "كتب السنة", [
        6418,   # أصول السنة لأحمد بن حنبل
        7623,   # الرد على الجهمية والزنادقة للإمام أحمد
        9697,   # خلق أفعال العباد للبخاري
        8680,   # نقض الدارمي على المريسي
        13023,  # الرد على الجهمية للدارمي
        6484,   # شرح السنة للمزني
        5930,   # السنة لابن أبي عاصم
        323,    # السنة لعبد الله بن أحمد
        13032,  # السنة للمروزي
        13127,  # صريح السنة للطبري
        1077,   # السنة لأبي بكر بن الخلال
        13011,  # التوحيد لابن خزيمة
        8601,   # شرح السنة للبربهاري
        13035,  # الشريعة للآجري
        8206,   # الإبانة الكبرى لابن بطة
        9698,   # أصول السنة لابن أبي زمنين
        9200,   # شرح أصول اعتقاد أهل السنة والجماعة للالكائي
        1427,   # ذم الكلام وأهله للهروي
        6446,   # الحجة في بيان المحجة
    ]),
    # the fatwas of the permanent committee
    ("lajna", "اللجنة الدائمة للإفتاء", "اللجنة الدائمة", LAJNA),
    # found by name (the first is asked first when a reader looks a word up)
    ("maajim", "المعاجم", "المعاجم", ["مختار الصحاح", 12145, "مقاييس اللغة", "لسان العرب"]),  # 12145: المصباح المنير في غريب الشرح الكبير
    # «منهج طالب العلم»: in order, from the first step to the last
    ("minhaj", "منهج طالب العلم", "المنهج", [
        "ثلاثة الأصول",
        "كشف الشبهات",
        "القواعد المثلى في صفات الله وأسمائه الحسنى",
        "العقيدة الواسطية",
        "الملخص في شرح كتاب التوحيد",
        "شرح لمعة الاعتقاد",
        "جامع العلوم والحكم",
        "مدارج السالكين",
        "إغاثة اللهفان في مصايد الشيطان",
        "اقتضاء الصراط المستقيم لمخالفة أصحاب الجحيم",
        "مجموع الفتاوى",
    ]),
]

_lock = threading.Lock()
_next = [0.0]
GAP = 0.6  # at most ~2 requests a second, so «تراث» does not refuse us


def _wait_turn():
    with _lock:
        now = time.time()
        t = max(now, _next[0])
        _next[0] = t + GAP
    time.sleep(max(0, t - now))


def get(url, tries=8):
    for i in range(tries):
        _wait_turn()
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60) as r:
                return json.loads(r.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            if i == tries - 1 or e.code not in (429, 500, 502, 503, 504):
                raise
            wait = int(e.headers.get("Retry-After") or 0) or (5 + i * 5)
            time.sleep(min(wait, 60))
        except Exception:  # noqa: BLE001
            if i == tries - 1:
                raise
            time.sleep(3 + i * 3)


META = Path("bookcache/meta")
START = time.time()


# details fetched once and kept in the repository, so a build does not ask «تراث» for them again
try:
    SEED = json.loads(Path("tool/meta_seed.json").read_text(encoding="utf-8"))
except Exception:  # noqa: BLE001
    SEED = {}


def book_meta(bid):
    if str(bid) in SEED:
        return dict(SEED[str(bid)])
    f = META / f"{bid}.json"
    if f.exists():
        try:
            return json.loads(f.read_text(encoding="utf-8"))
        except Exception:  # noqa: BLE001
            pass
    if time.time() - START > 20 * 60:
        return None  # comes with the next build (the rest are kept in the cache)
    try:
        j = get(f"https://api.turath.io/book?id={bid}&include=indexes&ver=3")
    except Exception as e:  # noqa: BLE001
        print("skip book", bid, e)
        return None
    out = _meta(bid, j)
    if out:
        META.mkdir(parents=True, exist_ok=True)
        f.write_text(json.dumps(out, ensure_ascii=False), encoding="utf-8")
    return out


def _meta(bid, j):
    m = j.get("meta") or {}
    ix = j.get("indexes") or {}
    pages = len(ix.get("page_map") or [])
    if not m.get("name") or pages == 0:
        return None
    return {
        "id": bid,
        "name": m["name"].strip(),
        "pages": pages,
        "vols": len(ix.get("volumes") or []) or 1,
        "cat": m.get("cat_id") or 0,
        "heads": len(ix.get("headings") or []),
        "info": (m.get("info") or "").strip()[:600],
    }


def main():
    try:
        data = get("https://files.turath.io/data-v3.json")
    except Exception as e:  # noqa: BLE001
        print("turath not reachable, keeping the old catalog:", e)
        return
    authors = data.get("authors") or {}
    cats = {int(k): v.get("name", "") for k, v in (data.get("cats") or {}).items()}

    out = []
    for key, name, short, hon, death, aid, words in SCHOLARS:
        a = authors.get(str(aid)) if aid else None
        if a is None or not any(w in a.get("name", "") for w in words):
            found = [x for x in authors.values() if any(w in x.get("name", "") for w in words)]
            found.sort(key=lambda x: -len(x.get("books") or []))
            a = found[0] if found else None
        if a is None:
            print("author not found:", short)
            out.append({"key": key, "name": name, "short": short, "honorific": hon, "death": death, "authorId": 0, "books": []})
            continue
        ids = list(dict.fromkeys(a.get("books") or []))
        with ThreadPoolExecutor(2) as ex:
            books = [b for b in ex.map(book_meta, ids) if b]
        for b in books:
            b["catName"] = cats.get(b["cat"], "")
        books.sort(key=lambda b: b["name"])
        print(short, a.get("id"), len(books), "books")
        out.append({"key": key, "name": name, "short": short, "honorific": hon, "death": death,
                    "authorId": a.get("id"), "books": books})

    # sections of books by many authors, each book chosen by its number in «تراث»
    for key, name, short, ids in COLLECTIONS:
        all_books = data.get("books") or {}
        if isinstance(all_books, list):
            all_books = {str(b.get("id")): b for b in all_books}
        found = []
        for want in ids:
            if isinstance(want, int):
                found.append(want)
                continue
            # the book whose name is this one (its edition may follow), the fullest if several
            cand = [b for b in all_books.values()
                    if (b.get("name") or "").strip() == want or (b.get("name") or "").startswith(want + " -")
                    or (b.get("name") or "").startswith(want + " (")]
            cand.sort(key=lambda b: -(b.get("page_count") or 0))
            if cand:
                print("  ", want, "->", cand[0]["id"], cand[0]["name"], "| others:", [(b["id"], b["name"]) for b in cand[1:4]])
                found.append(int(cand[0]["id"]))
            else:
                near = [(b["id"], b["name"]) for b in all_books.values() if want in (b.get("name") or "")][:8]
                print("  not found:", want, "| near:", near)
        ids = found
        with ThreadPoolExecutor(2) as ex:
            got = {b["id"]: b for b in ex.map(book_meta, ids) if b}
        books = [got[i] for i in ids if i in got]  # kept in the order written here
        for b in books:
            b["catName"] = cats.get(b["cat"], "")
        print(short, len(books), "of", len(ids), "books")
        out.append({"key": key, "name": name, "short": short, "honorific": "", "death": None, "authorId": 0,
                    "kind": "collection", "books": books})

    if sum(len(s["books"]) for s in out) == 0:
        print("no books found, keeping the old catalog")
        return
    OUT.write_text(json.dumps({"made": int(time.time()), "scholars": out}, ensure_ascii=False, separators=(",", ":")),
                   encoding="utf-8")
    print("catalog written", OUT.stat().st_size, "bytes")


if __name__ == "__main__":
    sys.exit(main())
