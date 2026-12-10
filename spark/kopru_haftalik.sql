-- Oturum 6 | Ödev: bir hafta önceyle karşılaştırma
-- Bu dosyayı siz dolduruyorsunuz. Çalıştırma, terminalde depo kökünden:
--   bash oturumlar/06/spark.sh -f spark/kopru_haftalik.sql
-- Dosya kendi başına çalışır: ikinci kez çalıştığında aynı tabloyu verir.

-- Adım 1. lake.gold.kopru_haftalik tablosu
-- Kaynak: lake.gold.kopru_saatlik. Her köprü, gün ve saat için bir satır. Kolonlar:
--   kopru, tarih, saat, ort_arac  kaynak tablodaki gibi
--   gecen_hafta                   aynı köprüde, 7 gün önce, aynı saatteki ort_arac
--   fark                          ort_arac - gecen_hafta, bir ondalıkla
-- 7 gün önceki satırı olmayan satırlar tabloya girmez.
CREATE OR REPLACE TABLE lake.gold.kopru_haftalik
USING iceberg
AS
SELECT b.kopru, b.tarih, b.saat, b.ort_arac,
       g.ort_arac AS gecen_hafta,
       round(b.ort_arac - g.ort_arac, 1) AS fark
FROM lake.gold.kopru_saatlik b
JOIN lake.gold.kopru_saatlik g
  ON b.kopru = g.kopru
 AND b.saat = g.saat
 AND g.tarih = date_sub(b.tarih, 7);

-- Adım 2. Bakım ekibinin sorusu: gece 03.00'te trafiği haftadan haftaya en çok oynayan köprü
-- Her köprü için saat 3 satırlarında fark'ın mutlak değerinin ortalaması (abs), büyükten küçüğe.
SELECT kopru, round(avg(abs(fark)), 1) AS ort_oynama
FROM lake.gold.kopru_haftalik
WHERE saat = 3
GROUP BY kopru
ORDER BY ort_oynama DESC;

-- Performans notu. Her sorunun altındaki Cevap satırını doldurun; satırlar -- ile başlar.
-- 1. Spark Adım 1'deki join için hangi stratejiyi seçti? Planın hangi satırında gördünüz, neden bu stratejiyi seçti?
-- Cevap: Spark BroadcastHashJoin seçti. Planda "BroadcastHashJoin [kopru, saat, date_sub(tarih, 7)], [kopru, saat, tarih], Inner, BuildRight" satırında görünüyor, altında BroadcastExchange var.
-- Neden: kopru_saatlik tablosu tek dosya, 40083 satır ve yaklaşık 208 KB; Spark'ın yayın eşiğinin (varsayılan 10 MB) çok altında.
-- Küçük taraf bütün çalışanlara yayınlandığı için iki tarafı sıralayıp karıştırmaya (SortMergeJoin) gerek kalmadı.

-- 2. lake.gold.kopru_haftalik kaç dosyadan oluşuyor? Bu tabloya partition ekler miydiniz? Neden?
-- Cevap: lake.gold.kopru_haftalik tek dosyadan oluşuyor; ortalama dosya boyutu 261,3 KB (37226 satır).
-- Partition eklemezdim. Uygulama 4'te her yazma bir küçük dosya ve bir snapshot bıraktı: yedi gecede 7 dosya, ortalama 3,0 KB, 7 snapshot.
-- Bu dosyaları tek dosyada birleştirmek için compaction gerekti (7 dosya 1 dosyaya, 7,7 KB) ve eski snapshot'ları temizlemek için expire_snapshots çalıştırmak gerekti.
-- Bu tabloyu tarihe göre partition'lasaydım her gün için ayrı bir dosya çıkardı ve Uygulama 4'tekine benzer yüzlerce küçük dosya oluşurdu.
-- 261 KB'lık tek dosya zaten tek seferde okunuyor; partition sorguyu hızlandırmaz, yalnızca dosya sayısını ve bakım yükünü artırır.

-- 3. Adım 2'nin sonucuna göre bakım ekibi geçen haftanın gece trafiğine hangi köprüde en az güvenebilir?
-- Cevap: Yavuz Sultan Selim Köprüsü. Adım 2'nin sonucunda gece 03.00'te haftadan haftaya ortalama oynaması 13.1 ile en yüksek köprü bu; sırayla Haliç 7.2, 15 Temmuz Şehitler 6.0, Fatih Sultan Mehmet 5.5 ve Galata 4.5 geliyor.
-- Yani geçen haftanın aynı saatine bakarak yapılacak plan bu köprüde en çok sapar, geçen haftanın gece trafiğine en az burada güvenilir. Galata Köprüsü ise en az oynayan, en güvenilir köprü.