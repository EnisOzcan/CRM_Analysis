-- ============================================================
--  CRM ANALİZİ — PostgreSQL
--  Kapsam: EDA → RFM → Churn → CLV → Cohort → KPI
--  Tablolar: musteriler, siparisler, etkilesimler
-- ============================================================


-- ============================================================
-- 0. TABLO OLUŞTURMA & VERİ YÜKLEME
-- ============================================================

DROP TABLE IF EXISTS etkilesimler;
DROP TABLE IF EXISTS siparisler;
DROP TABLE IF EXISTS musteriler;

CREATE TABLE musteriler (
    musteri_id      VARCHAR(10)  PRIMARY KEY,
    ad_soyad        VARCHAR(100),
    cinsiyet        VARCHAR(10),
    yas             INT,
    sehir           VARCHAR(50),
    segment         VARCHAR(20),
    kayit_tarihi    DATE,
    churn_durumu    SMALLINT,    -- 0: Aktif, 1: Churned
    email_onay      SMALLINT,
    sms_onay        SMALLINT
);

CREATE TABLE siparisler (
    siparis_id      VARCHAR(10)  PRIMARY KEY,
    musteri_id      VARCHAR(10)  REFERENCES musteriler(musteri_id),
    siparis_tarihi  DATE,
    kategori        VARCHAR(30),
    urun            VARCHAR(50),
    birim_fiyat     NUMERIC(10,2),
    adet            INT,
    indirim_orani   NUMERIC(4,2),
    net_tutar       NUMERIC(10,2),
    kanal           VARCHAR(30),
    iade_durumu     SMALLINT     -- 0: Normal, 1: İade
);

CREATE TABLE etkilesimler (
    etkilesim_id    VARCHAR(10)  PRIMARY KEY,
    musteri_id      VARCHAR(10)  REFERENCES musteriler(musteri_id),
    tarih           DATE,
    tip             VARCHAR(40),
    sonuc           VARCHAR(20),
    sure_dk         INT,
    kanal           VARCHAR(30),
    memnuniyet      SMALLINT     -- 1-5 puan
);

-- CSV'leri yükle (psql \copy komutu veya pgAdmin import):
-- \copy musteriler    FROM 'musteriler.csv'    CSV HEADER ENCODING 'UTF8';
-- \copy siparisler    FROM 'siparisler.csv'    CSV HEADER ENCODING 'UTF8';
-- \copy etkilesimler  FROM 'etkilesimler.csv'  CSV HEADER ENCODING 'UTF8';


-- ============================================================
-- 1. VERİ KALİTESİ & GENEL BAKIŞ
-- ============================================================

-- Satır sayıları
SELECT 'musteriler'   AS tablo, COUNT(*) AS satir_sayisi FROM musteriler
UNION ALL
SELECT 'siparisler',            COUNT(*)                 FROM siparisler
UNION ALL
SELECT 'etkilesimler',          COUNT(*)                 FROM etkilesimler;

-- Eksik değer kontrolü — musteriler
SELECT
    COUNT(*) FILTER (WHERE ad_soyad      IS NULL) AS eksik_ad_soyad,
    COUNT(*) FILTER (WHERE yas           IS NULL) AS eksik_yas,
    COUNT(*) FILTER (WHERE sehir         IS NULL) AS eksik_sehir,
    COUNT(*) FILTER (WHERE kayit_tarihi  IS NULL) AS eksik_kayit_tarihi
FROM musteriler;

-- Sipariş tarih aralığı
SELECT
    MIN(siparis_tarihi) AS ilk_siparis,
    MAX(siparis_tarihi) AS son_siparis,
    MAX(siparis_tarihi) - MIN(siparis_tarihi) AS sure_gun
FROM siparisler;


-- ============================================================
-- 2. EDA — MÜŞTERİ DEMOGRAFİSİ
-- ============================================================

-- Cinsiyet dağılımı
SELECT
    cinsiyet,
    COUNT(*)                              AS musteri_sayisi,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS yuzde
FROM musteriler
GROUP BY cinsiyet
ORDER BY musteri_sayisi DESC;

-- Segment dağılımı
SELECT
    segment,
    COUNT(*)                              AS musteri_sayisi,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS yuzde
FROM musteriler
GROUP BY segment
ORDER BY musteri_sayisi DESC;

-- Şehir dağılımı (Top 10)
SELECT
    sehir,
    COUNT(*) AS musteri_sayisi
FROM musteriler
GROUP BY sehir
ORDER BY musteri_sayisi DESC
LIMIT 10;

-- Yaş istatistikleri
SELECT
    ROUND(AVG(yas), 1)                    AS ort_yas,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY yas) AS medyan_yas,
    MIN(yas)                              AS min_yas,
    MAX(yas)                              AS max_yas,
    ROUND(STDDEV(yas), 1)                 AS std_yas
FROM musteriler;

-- Yaş grubuna göre dağılım
SELECT
    CASE
        WHEN yas BETWEEN 18 AND 24 THEN '18-24'
        WHEN yas BETWEEN 25 AND 34 THEN '25-34'
        WHEN yas BETWEEN 35 AND 44 THEN '35-44'
        WHEN yas BETWEEN 45 AND 54 THEN '45-54'
        ELSE '55+'
    END                                   AS yas_grubu,
    COUNT(*)                              AS musteri_sayisi
FROM musteriler
GROUP BY yas_grubu
ORDER BY yas_grubu;

-- Segment × Cinsiyet çapraz tablo
SELECT
    segment,
    COUNT(*) FILTER (WHERE cinsiyet = 'Erkek') AS erkek,
    COUNT(*) FILTER (WHERE cinsiyet = 'Kadın') AS kadin,
    COUNT(*)                                   AS toplam
FROM musteriler
GROUP BY segment
ORDER BY toplam DESC;

-- Aylık yeni müşteri kaydı trendi
SELECT
    TO_CHAR(kayit_tarihi, 'YYYY-MM') AS kayit_ay,
    COUNT(*)                          AS yeni_musteri
FROM musteriler
GROUP BY kayit_ay
ORDER BY kayit_ay;


-- ============================================================
-- 3. EDA — SATIŞ ANALİZİ
-- ============================================================

-- Genel satış özeti
SELECT
    COUNT(*)                                          AS siparis_sayisi,
    COUNT(DISTINCT musteri_id)                        AS siparis_yapan_musteri,
    ROUND(SUM(net_tutar), 0)                          AS toplam_ciro,
    ROUND(AVG(net_tutar), 2)                          AS ort_siparis_tutari,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY net_tutar)::NUMERIC, 2) AS medyan_siparis,
    COUNT(*) FILTER (WHERE iade_durumu = 1)           AS iade_sayisi,
    ROUND(AVG(iade_durumu) * 100, 1)                  AS iade_orani_pct
FROM siparisler;

-- Aylık ciro trendi
SELECT
    TO_CHAR(siparis_tarihi, 'YYYY-MM')  AS ay,
    COUNT(*)                             AS siparis_sayisi,
    ROUND(SUM(net_tutar), 0)             AS ciro,
    ROUND(AVG(net_tutar), 2)             AS ort_tutar
FROM siparisler
WHERE iade_durumu = 0
GROUP BY ay
ORDER BY ay;

-- Kategoriye göre ciro
SELECT
    kategori,
    COUNT(*)                  AS siparis_sayisi,
    ROUND(SUM(net_tutar), 0)  AS toplam_ciro,
    ROUND(AVG(net_tutar), 2)  AS ort_tutar,
    ROUND(SUM(net_tutar) * 100.0 / SUM(SUM(net_tutar)) OVER (), 1) AS ciro_pct
FROM siparisler
WHERE iade_durumu = 0
GROUP BY kategori
ORDER BY toplam_ciro DESC;

-- Kanala göre satış
SELECT
    kanal,
    COUNT(*)                  AS siparis_sayisi,
    ROUND(SUM(net_tutar), 0)  AS toplam_ciro,
    ROUND(AVG(net_tutar), 2)  AS ort_tutar
FROM siparisler
WHERE iade_durumu = 0
GROUP BY kanal
ORDER BY toplam_ciro DESC;

-- Segment × Kategori ciro matrisi
SELECT
    m.segment,
    s.kategori,
    ROUND(SUM(s.net_tutar), 0)  AS ciro
FROM siparisler s
JOIN musteriler m USING (musteri_id)
WHERE s.iade_durumu = 0
GROUP BY m.segment, s.kategori
ORDER BY m.segment, ciro DESC;


-- ============================================================
-- 4. RFM ANALİZİ
-- ============================================================

-- Referans tarihi
-- Değiştirmek için: '2025-01-01'::DATE yerine istediğin tarihi yaz

WITH rfm_raw AS (
    SELECT
        musteri_id,
        '2025-01-01'::DATE - MAX(siparis_tarihi)  AS recency,
        COUNT(siparis_id)                          AS frequency,
        ROUND(SUM(net_tutar), 2)                   AS monetary
    FROM siparisler
    WHERE iade_durumu = 0
    GROUP BY musteri_id
),
rfm_skorlar AS (
    SELECT
        musteri_id,
        recency,
        frequency,
        monetary,
        -- Recency: düşük gün = yüksek skor
        NTILE(5) OVER (ORDER BY recency DESC)    AS r_skor,
        NTILE(5) OVER (ORDER BY frequency ASC)  AS f_skor,
        NTILE(5) OVER (ORDER BY monetary ASC)   AS m_skor
    FROM rfm_raw
),
rfm_segmentler AS (
    SELECT
        musteri_id,
        recency,
        frequency,
        monetary,
        r_skor,
        f_skor,
        m_skor,
        r_skor + f_skor + m_skor                AS rfm_toplam,
        CONCAT(r_skor, f_skor, m_skor)          AS rfm_kodu,
        CASE
            WHEN r_skor >= 4 AND f_skor >= 4 AND m_skor >= 4 THEN 'Şampiyonlar'
            WHEN r_skor >= 3 AND f_skor >= 3                  THEN 'Sadık Müşteriler'
            WHEN r_skor >= 4 AND f_skor <= 2                  THEN 'Son Kazanılanlar'
            WHEN r_skor >= 3 AND f_skor <= 2                  THEN 'Umut Vaad Edenler'
            WHEN r_skor <= 2 AND f_skor >= 4                  THEN 'Risk Altında'
            WHEN r_skor <= 2 AND f_skor >= 3                  THEN 'Kaybedilemeyecekler'
            WHEN r_skor <= 2 AND f_skor <= 2                  THEN 'Kaybedilmekte'
            ELSE 'Uykuda'
        END                                     AS segment
    FROM rfm_skorlar
)
SELECT * FROM rfm_segmentler
ORDER BY rfm_toplam DESC;

-- RFM segment özeti
WITH rfm_raw AS (
    SELECT musteri_id,
           '2025-01-01'::DATE - MAX(siparis_tarihi) AS recency,
           COUNT(siparis_id)   AS frequency,
           SUM(net_tutar)      AS monetary
    FROM siparisler WHERE iade_durumu = 0 GROUP BY musteri_id
),
rfm_skorlar AS (
    SELECT musteri_id, recency, frequency, monetary,
           NTILE(5) OVER (ORDER BY recency DESC)   AS r_skor,
           NTILE(5) OVER (ORDER BY frequency ASC) AS f_skor,
           NTILE(5) OVER (ORDER BY monetary ASC)  AS m_skor
    FROM rfm_raw
),
rfm_segmentler AS (
    SELECT musteri_id, recency, frequency, monetary,
        CASE
            WHEN r_skor >= 4 AND f_skor >= 4 AND m_skor >= 4 THEN 'Şampiyonlar'
            WHEN r_skor >= 3 AND f_skor >= 3                  THEN 'Sadık Müşteriler'
            WHEN r_skor >= 4 AND f_skor <= 2                  THEN 'Son Kazanılanlar'
            WHEN r_skor >= 3 AND f_skor <= 2                  THEN 'Umut Vaad Edenler'
            WHEN r_skor <= 2 AND f_skor >= 4                  THEN 'Risk Altında'
            WHEN r_skor <= 2 AND f_skor >= 3                  THEN 'Kaybedilemeyecekler'
            WHEN r_skor <= 2 AND f_skor <= 2                  THEN 'Kaybedilmekte'
            ELSE 'Uykuda'
        END AS rfm_segment
    FROM rfm_skorlar
)
SELECT
    rfm_segment,
    COUNT(*)                         AS musteri_sayisi,
    ROUND(AVG(recency))              AS ort_recency_gun,
    ROUND(AVG(frequency), 1)         AS ort_siparis_sayisi,
    ROUND(AVG(monetary), 0)          AS ort_harcama
FROM rfm_segmentler
GROUP BY rfm_segment
ORDER BY musteri_sayisi DESC;


-- ============================================================
-- 5. CHURN ANALİZİ
-- ============================================================

-- Genel churn oranı
SELECT
    COUNT(*) FILTER (WHERE churn_durumu = 0)  AS aktif,
    COUNT(*) FILTER (WHERE churn_durumu = 1)  AS churned,
    ROUND(AVG(churn_durumu) * 100, 1)         AS churn_orani_pct
FROM musteriler;

-- Segmente göre churn oranı
SELECT
    segment,
    COUNT(*)                                   AS toplam_musteri,
    COUNT(*) FILTER (WHERE churn_durumu = 1)   AS churned,
    ROUND(AVG(churn_durumu) * 100, 1)          AS churn_orani_pct
FROM musteriler
GROUP BY segment
ORDER BY churn_orani_pct DESC;

-- Şehre göre churn oranı (Top 10)
SELECT
    sehir,
    COUNT(*)                                   AS toplam_musteri,
    COUNT(*) FILTER (WHERE churn_durumu = 1)   AS churned,
    ROUND(AVG(churn_durumu) * 100, 1)          AS churn_orani_pct
FROM musteriler
GROUP BY sehir
ORDER BY churn_orani_pct DESC
LIMIT 10;

-- Churned vs Aktif — davranışsal karşılaştırma
WITH musteri_stats AS (
    SELECT
        m.musteri_id,
        m.churn_durumu,
        COUNT(s.siparis_id)                    AS siparis_sayisi,
        COALESCE(SUM(s.net_tutar), 0)          AS toplam_harcama,
        '2025-01-01'::DATE - MAX(s.siparis_tarihi) AS recency
    FROM musteriler m
    LEFT JOIN siparisler s ON m.musteri_id = s.musteri_id AND s.iade_durumu = 0
    GROUP BY m.musteri_id, m.churn_durumu
),
sikayet_stats AS (
    SELECT
        musteri_id,
        COUNT(*) FILTER (WHERE tip = 'Şikayet')  AS sikayet_sayisi,
        ROUND(AVG(memnuniyet), 2)                AS ort_memnuniyet
    FROM etkilesimler
    GROUP BY musteri_id
)
SELECT
    CASE WHEN ms.churn_durumu = 1 THEN 'Churned' ELSE 'Aktif' END AS durum,
    COUNT(*)                           AS musteri_sayisi,
    ROUND(AVG(ms.siparis_sayisi), 1)   AS ort_siparis,
    ROUND(AVG(ms.toplam_harcama), 0)   AS ort_harcama,
    ROUND(AVG(ms.recency))             AS ort_recency_gun,
    ROUND(AVG(ss.sikayet_sayisi), 2)   AS ort_sikayet,
    ROUND(AVG(ss.ort_memnuniyet), 2)   AS ort_memnuniyet
FROM musteri_stats ms
LEFT JOIN sikayet_stats ss USING (musteri_id)
GROUP BY ms.churn_durumu
ORDER BY ms.churn_durumu;


-- ============================================================
-- 6. MÜŞTERİ YAŞAM BOYU DEĞERİ (CLV)
-- ============================================================

WITH musteri_omur AS (
    SELECT
        musteri_id,
        SUM(net_tutar)                         AS toplam_harcama,
        COUNT(siparis_id)                      AS siparis_sayisi,
        MIN(siparis_tarihi)                    AS ilk_satin_alma,
        MAX(siparis_tarihi)                    AS son_satin_alma,
        GREATEST(
            (MAX(siparis_tarihi) - MIN(siparis_tarihi)) / 30.0,
            1
        )                                      AS musteri_omru_ay
    FROM siparisler
    WHERE iade_durumu = 0
    GROUP BY musteri_id
),
clv AS (
    SELECT
        musteri_id,
        toplam_harcama,
        siparis_sayisi,
        ROUND(toplam_harcama / siparis_sayisi, 2)    AS ort_siparis_degeri,
        ROUND(siparis_sayisi / musteri_omru_ay, 3)   AS aylik_satin_alma_hz,
        -- CLV = ort sipariş × aylık frekans × 24 ay projeksiyon
        ROUND(
            (toplam_harcama / siparis_sayisi)
            * (siparis_sayisi / musteri_omru_ay)
            * 24, 0
        )                                            AS clv_24ay
    FROM musteri_omur
)
SELECT
    m.segment,
    COUNT(*)                          AS musteri_sayisi,
    ROUND(AVG(c.clv_24ay), 0)         AS ort_clv,
    ROUND(MIN(c.clv_24ay), 0)         AS min_clv,
    ROUND(MAX(c.clv_24ay), 0)         AS max_clv,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY c.clv_24ay)::NUMERIC, 0) AS medyan_clv
FROM clv c
JOIN musteriler m USING (musteri_id)
GROUP BY m.segment
ORDER BY ort_clv DESC;

-- Pareto: en yüksek CLV'li %20 müşterinin ciro payı
WITH musteri_omur AS (
    SELECT musteri_id,
           SUM(net_tutar) AS toplam_harcama,
           COUNT(siparis_id) AS siparis_sayisi,
           GREATEST((MAX(siparis_tarihi) - MIN(siparis_tarihi)) / 30.0, 1) AS musteri_omru_ay
    FROM siparisler WHERE iade_durumu = 0 GROUP BY musteri_id
),
clv AS (
    SELECT musteri_id,
           ROUND((toplam_harcama / siparis_sayisi) * (siparis_sayisi / musteri_omru_ay) * 24, 0) AS clv_24ay
    FROM musteri_omur
),
ranked AS (
    SELECT musteri_id, clv_24ay,
           NTILE(5) OVER (ORDER BY clv_24ay DESC) AS dilim
    FROM clv
)
SELECT
    dilim,
    COUNT(*)                                        AS musteri_sayisi,
    ROUND(SUM(clv_24ay), 0)                         AS toplam_clv,
    ROUND(SUM(clv_24ay) * 100.0 / SUM(SUM(clv_24ay)) OVER (), 1) AS clv_pct
FROM ranked
GROUP BY dilim
ORDER BY dilim;


-- ============================================================
-- 7. COHORT / RETENTION ANALİZİ
-- ============================================================

WITH ilk_siparis AS (
    SELECT
        musteri_id,
        DATE_TRUNC('month', MIN(siparis_tarihi)) AS cohort_ay
    FROM siparisler
    GROUP BY musteri_id
),
siparis_ay AS (
    SELECT
        s.musteri_id,
        i.cohort_ay,
        DATE_TRUNC('month', s.siparis_tarihi) AS siparis_ay,
        EXTRACT(YEAR FROM AGE(
            DATE_TRUNC('month', s.siparis_tarihi),
            i.cohort_ay
        )) * 12
        + EXTRACT(MONTH FROM AGE(
            DATE_TRUNC('month', s.siparis_tarihi),
            i.cohort_ay
        ))                                     AS ay_farki
    FROM siparisler s
    JOIN ilk_siparis i USING (musteri_id)
),
cohort_data AS (
    SELECT
        cohort_ay,
        ay_farki,
        COUNT(DISTINCT musteri_id) AS musteri_sayisi
    FROM siparis_ay
    GROUP BY cohort_ay, ay_farki
),
cohort_boyut AS (
    SELECT cohort_ay, musteri_sayisi AS baslangic_buyuklugu
    FROM cohort_data
    WHERE ay_farki = 0
)
SELECT
    TO_CHAR(cd.cohort_ay, 'YYYY-MM')   AS cohort,
    cd.ay_farki,
    cd.musteri_sayisi,
    ROUND(cd.musteri_sayisi * 100.0 / cb.baslangic_buyuklugu, 1) AS retention_pct
FROM cohort_data cd
JOIN cohort_boyut cb USING (cohort_ay)
WHERE cd.cohort_ay >= '2023-01-01'   -- Son dönem cohortları
  AND cd.ay_farki <= 11
ORDER BY cd.cohort_ay, cd.ay_farki;


-- ============================================================
-- 8. MÜŞTERİ HİZMETLERİ & MEMNUNİYET
-- ============================================================

-- Etkileşim tipi dağılımı
SELECT
    tip,
    COUNT(*)                               AS adet,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct,
    ROUND(AVG(memnuniyet), 2)              AS ort_memnuniyet,
    ROUND(AVG(sure_dk), 1)                 AS ort_sure_dk
FROM etkilesimler
GROUP BY tip
ORDER BY adet DESC;

-- Sonuç dağılımı
SELECT
    sonuc,
    COUNT(*)                               AS adet,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct
FROM etkilesimler
GROUP BY sonuc
ORDER BY adet DESC;

-- Memnuniyet puan dağılımı (1-5)
SELECT
    memnuniyet,
    COUNT(*)  AS adet,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS pct
FROM etkilesimler
GROUP BY memnuniyet
ORDER BY memnuniyet;

-- Şikayet çözüm metrikleri
SELECT
    COUNT(*)                                             AS toplam_sikayet,
    COUNT(*) FILTER (WHERE sonuc = 'Çözüldü')           AS cozulen,
    ROUND(AVG(CASE WHEN sonuc='Çözüldü' THEN 1.0 ELSE 0 END) * 100, 1) AS cozum_orani_pct,
    ROUND(AVG(sure_dk), 1)                               AS ort_sure_dk,
    ROUND(AVG(memnuniyet), 2)                            AS ort_memnuniyet
FROM etkilesimler
WHERE tip = 'Şikayet';

-- Segmente göre memnuniyet karşılaştırması
SELECT
    m.segment,
    ROUND(AVG(e.memnuniyet), 2)  AS ort_memnuniyet,
    COUNT(e.etkilesim_id)        AS etkilesim_sayisi,
    COUNT(e.etkilesim_id) FILTER (WHERE e.tip = 'Şikayet') AS sikayet_sayisi
FROM etkilesimler e
JOIN musteriler m USING (musteri_id)
GROUP BY m.segment
ORDER BY ort_memnuniyet DESC;


-- ============================================================
-- 9. ÖZET KPI DASHBOARD
-- ============================================================

SELECT
    -- Müşteri metrikleri
    (SELECT COUNT(*)   FROM musteriler)                          AS toplam_musteri,
    (SELECT COUNT(*)   FROM musteriler WHERE churn_durumu = 0)   AS aktif_musteri,
    (SELECT ROUND(AVG(churn_durumu) * 100, 1) FROM musteriler)  AS churn_orani_pct,

    -- Satış metrikleri
    (SELECT ROUND(SUM(net_tutar), 0) FROM siparisler
     WHERE iade_durumu = 0)                                      AS toplam_ciro,
    (SELECT COUNT(*)   FROM siparisler)                          AS toplam_siparis,
    (SELECT ROUND(AVG(net_tutar), 2) FROM siparisler)            AS ort_siparis_tutari,
    (SELECT ROUND(AVG(iade_durumu) * 100, 1) FROM siparisler)   AS iade_orani_pct,

    -- Etkileşim metrikleri
    (SELECT ROUND(AVG(memnuniyet), 2) FROM etkilesimler)        AS ort_memnuniyet,
    (SELECT COUNT(*) FROM etkilesimler WHERE tip = 'Şikayet')   AS toplam_sikayet,

    -- İletişim tercihleri
    (SELECT ROUND(AVG(email_onay) * 100, 1) FROM musteriler)    AS email_onay_pct,
    (SELECT ROUND(AVG(sms_onay)   * 100, 1) FROM musteriler)    AS sms_onay_pct;
