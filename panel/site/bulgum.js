bulgu(async () => {
  const m4 = (await yukle("hat_detay")).M4;
  const haftaIci = m4.s[0];
  const cumartesi = m4.s[1];
  const gecenSaatler = SAATLER.filter((h) => h >= 10 && h <= 16 && cumartesi[h] > haftaIci[h]);
  const enFarkli = gecenSaatler.reduce((a, b) => (cumartesi[b] - haftaIci[b] > cumartesi[a] - haftaIci[a] ? b : a));
  const fark = Math.round((cumartesi[enFarkli] / haftaIci[enFarkli] - 1) * 100);

  return {
    baslik: "M4'te cumartesi öğlen hafta içinden kalabalık",
    metin: [
      `M4 metrosu sabah işe gidiş saatinde en çok hafta içi doluyor. Saat ${saat(8)} diliminde olağan bir hafta içi günde ${okunur(haftaIci[8])}, cumartesi ise ${okunur(cumartesi[8])} yolculuk yapılıyor.`,
      `Öğlen ise durum tersine dönüyor. Saat ${saat(enFarkli)} diliminde cumartesi ${okunur(cumartesi[enFarkli])}, hafta içi ${okunur(haftaIci[enFarkli])} yolculuk var. Cumartesi yüzde ${sayi(fark)} daha kalabalık. Nedeni alışveriş ve gezi yolculukları olabilir.`,
    ],
    cizgi: {
      etiketler: SAATLER.map(saat),
      birim: "yolculuk",
      seriler: [
        { ad: "Hafta içi", veri: haftaIci, renk: RENK.rayli },
        { ad: "Cumartesi", veri: cumartesi, renk: RENK.karayolu },
      ],
    },
    not: "Ocak-Mart 2024, olağan günlerin ortalaması.",
  };
});
