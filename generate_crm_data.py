"""
CRM Analizi için Sentetik Veri Üretici
Gerçekçi müşteri, sipariş ve etkileşim verileri oluşturur.
"""

import pandas as pd
import numpy as np
from datetime import datetime, timedelta
import random

np.random.seed(42)
random.seed(42)

# ── Sabitler ──────────────────────────────────────────────────────────────────
N_CUSTOMERS   = 2000
START_DATE    = datetime(2022, 1, 1)
END_DATE      = datetime(2024, 12, 31)
TOTAL_DAYS    = (END_DATE - START_DATE).days

CITIES = ["İstanbul", "Ankara", "İzmir", "Bursa", "Antalya",
          "Adana", "Konya", "Gaziantep", "Mersin", "Kocaeli"]
CITY_WEIGHTS = [0.30, 0.15, 0.12, 0.08, 0.07, 0.06, 0.05, 0.05, 0.06, 0.06]

SEGMENTS = ["Premium", "Standart", "Ekonomik"]
SEG_WEIGHTS = [0.20, 0.50, 0.30]

CATEGORIES = ["Elektronik", "Giyim", "Ev & Yaşam", "Kozmetik",
               "Spor", "Kitap & Hobi", "Gıda", "Otomotiv"]
CAT_WEIGHTS = [0.20, 0.18, 0.15, 0.12, 0.10, 0.08, 0.12, 0.05]

CHANNELS = ["Web", "Mobil App", "Mağaza", "Çağrı Merkezi"]
CH_WEIGHTS = [0.35, 0.30, 0.25, 0.10]

INTERACTION_TYPES = ["Satın Alma Sorgusu", "Şikayet", "Bilgi Talebi",
                     "İptal/İade", "Teknik Destek"]
INT_WEIGHTS = [0.35, 0.20, 0.25, 0.12, 0.08]

INT_OUTCOMES = ["Çözüldü", "Beklemede", "Yönlendirildi"]
OUT_WEIGHTS  = [0.70, 0.15, 0.15]

PRODUCTS = {
    "Elektronik" : ["Laptop", "Telefon", "Tablet", "Kulaklık", "Akıllı Saat"],
    "Giyim"      : ["Tişört", "Pantolon", "Elbise", "Mont", "Ayakkabı"],
    "Ev & Yaşam" : ["Koltuk", "Yastık", "Halı", "Aydınlatma", "Mutfak Gereçleri"],
    "Kozmetik"   : ["Parfüm", "Cilt Bakım", "Makyaj Seti", "Şampuan", "Deodorant"],
    "Spor"       : ["Spor Ayakkabı", "Forma", "Dambıl", "Yoga Matı", "Bisiklet"],
    "Kitap & Hobi": ["Roman", "Puzzle", "Boyama Seti", "Müzik Aleti", "Dergi"],
    "Gıda"       : ["Vitamin", "Protein Tozu", "Organik Ürün", "Çay/Kahve", "Atıştırmalık"],
    "Otomotiv"   : ["Araba Bakım", "Lastik", "Araç Aksesuarı", "Motor Yağı", "Oto Kokusu"],
}

SEG_PRICE_MULTIPLIER = {"Premium": 2.5, "Standart": 1.0, "Ekonomik": 0.5}
BASE_PRICES = {
    "Elektronik": 3500, "Giyim": 400, "Ev & Yaşam": 800,
    "Kozmetik": 250, "Spor": 600, "Kitap & Hobi": 150,
    "Gıda": 120, "Otomotiv": 350,
}


def rand_date(start, end):
    return start + timedelta(days=random.randint(0, (end - start).days))


# ── 1. MÜŞTERİLER ─────────────────────────────────────────────────────────────
print("Müşteri verisi üretiliyor...")

first_names_m = ["Ahmet", "Mehmet", "Mustafa", "Ali", "Emre", "Burak",
                 "Can", "Cem", "Deniz", "Hasan", "Kemal", "Murat",
                 "Oğuz", "Serkan", "Tolga", "Ufuk", "Volkan", "Yasin"]
first_names_f = ["Ayşe", "Fatma", "Zeynep", "Elif", "Selin", "Merve",
                 "Büşra", "Ceren", "Derya", "Esra", "Gül", "Hande",
                 "İrem", "Kübra", "Leyla", "Melis", "Nisan", "Özge"]
last_names    = ["Yılmaz", "Kaya", "Demir", "Şahin", "Çelik", "Yıldız",
                 "Yıldırım", "Öztürk", "Arslan", "Doğan", "Koç", "Aydın",
                 "Erdoğan", "Özdemir", "Güneş", "Karaca", "Bulut", "Aslan"]

customers = []
for cid in range(1, N_CUSTOMERS + 1):
    gender  = random.choice(["Erkek", "Kadın"])
    fname   = random.choice(first_names_m if gender == "Erkek" else first_names_f)
    lname   = random.choice(last_names)
    age     = int(np.random.normal(38, 12))
    age     = max(18, min(75, age))
    city    = np.random.choice(CITIES, p=CITY_WEIGHTS)
    seg     = np.random.choice(SEGMENTS, p=SEG_WEIGHTS)
    reg_date = rand_date(START_DATE, END_DATE - timedelta(days=90))

    # Churn flag — Ekonomik segment daha yüksek churn
    churn_prob = {"Premium": 0.08, "Standart": 0.18, "Ekonomik": 0.35}[seg]
    is_churned = random.random() < churn_prob

    customers.append({
        "musteri_id"    : f"C{cid:04d}",
        "ad_soyad"      : f"{fname} {lname}",
        "cinsiyet"      : gender,
        "yas"           : age,
        "sehir"         : city,
        "segment"       : seg,
        "kayit_tarihi"  : reg_date.date(),
        "churn_durumu"  : int(is_churned),
        "email_onay"    : random.choice([1, 1, 1, 0]),   # %75 onaylı
        "sms_onay"      : random.choice([1, 1, 0]),
    })

df_customers = pd.DataFrame(customers)
print(f"  {len(df_customers)} müşteri oluşturuldu.")


# ── 2. SİPARİŞLER ─────────────────────────────────────────────────────────────
print("Sipariş verisi üretiliyor...")

orders = []
order_id = 1

for _, cust in df_customers.iterrows():
    seg        = cust["segment"]
    reg_date   = pd.to_datetime(cust["kayit_tarihi"])
    is_churned = cust["churn_durumu"]

    # Sipariş sayısı — segment ve churn'e göre
    if is_churned:
        n_orders = max(1, int(np.random.exponential(2)))
    else:
        mu = {"Premium": 12, "Standart": 6, "Ekonomik": 3}[seg]
        n_orders = max(1, int(np.random.exponential(mu)))

    for _ in range(n_orders):
        order_date = rand_date(reg_date.to_pydatetime(), END_DATE)
        category   = np.random.choice(CATEGORIES, p=CAT_WEIGHTS)
        product    = random.choice(PRODUCTS[category])
        base_price = BASE_PRICES[category]
        multiplier = SEG_PRICE_MULTIPLIER[seg]
        price      = round(base_price * multiplier * np.random.uniform(0.7, 1.5), 2)
        qty        = np.random.choice([1, 1, 1, 2, 2, 3], p=[0.4, 0.25, 0.15, 0.10, 0.06, 0.04])
        discount   = round(random.choice([0, 0, 0, 5, 10, 15, 20]) / 100, 2)
        net_amount = round(price * qty * (1 - discount), 2)
        channel    = np.random.choice(CHANNELS, p=CH_WEIGHTS)
        is_returned= 1 if random.random() < 0.06 else 0

        orders.append({
            "siparis_id"   : f"O{order_id:06d}",
            "musteri_id"   : cust["musteri_id"],
            "siparis_tarihi": order_date.date(),
            "kategori"     : category,
            "urun"         : product,
            "birim_fiyat"  : price,
            "adet"         : qty,
            "indirim_orani": discount,
            "net_tutar"    : net_amount,
            "kanal"        : channel,
            "iade_durumu"  : is_returned,
        })
        order_id += 1

df_orders = pd.DataFrame(orders)
print(f"  {len(df_orders)} sipariş oluşturuldu.")


# ── 3. MÜŞTERİ ETKİLEŞİMLERİ ──────────────────────────────────────────────────
print("Etkileşim verisi üretiliyor...")

interactions = []
inter_id = 1

for _, cust in df_customers.iterrows():
    reg_date  = pd.to_datetime(cust["kayit_tarihi"])
    n_inter   = max(0, int(np.random.exponential(3)))

    for _ in range(n_inter):
        idate   = rand_date(reg_date.to_pydatetime(), END_DATE)
        itype   = np.random.choice(INTERACTION_TYPES, p=INT_WEIGHTS)
        outcome = np.random.choice(INT_OUTCOMES, p=OUT_WEIGHTS)
        duration= max(1, int(np.random.normal(8, 4)))   # dakika

        interactions.append({
            "etkilesim_id"  : f"I{inter_id:06d}",
            "musteri_id"    : cust["musteri_id"],
            "tarih"         : idate.date(),
            "tip"           : itype,
            "sonuc"         : outcome,
            "sure_dk"       : duration,
            "kanal"         : random.choice(CHANNELS),
            "memnuniyet"    : random.randint(1, 5),     # 1-5 puan
        })
        inter_id += 1

df_interactions = pd.DataFrame(interactions)
print(f"  {len(df_interactions)} etkileşim oluşturuldu.")


# ── 4. KAYDET ─────────────────────────────────────────────────────────────────
df_customers.to_csv("musteriler.csv",     index=False, encoding="utf-8-sig")
df_orders.to_csv("siparisler.csv",        index=False, encoding="utf-8-sig")
df_interactions.to_csv("etkilesimler.csv",index=False, encoding="utf-8-sig")

print("\nVeri dosyaları kaydedildi:")
print(f"  musteriler.csv    — {len(df_customers):,} satır")
print(f"  siparisler.csv    — {len(df_orders):,} satır")
print(f"  etkilesimler.csv  — {len(df_interactions):,} satır")
