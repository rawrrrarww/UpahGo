-- Word matching behind F-AI-04/05/08 ranking reasons. Common Indonesian
-- function words ("dan", "yang", "jasa") must not count as a shared skill or
-- experience, while real roots still match through affixes.
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

select is(private.shares_word('Jasa Penulisan Dokumen Laporan dan Skripsi',
  'Masak nasi liwet dan lauk untuk 30 orang'), false,
  '"dan" alone is not a shared experience');
select is(private.shares_word('Tukang servis AC, kipas angin, mesin cuci',
  'Pasang dekorasi dan atur kursi tamu'), false,
  'An unrelated job sharing only "dan" does not match');
select is(private.shares_word('Jasa antar barang', 'Jasa titip belanja'), false,
  '"jasa" alone is not a shared skill');
select is(private.shares_word('Tukang servis AC, kipas angin, mesin cuci',
  'Pasang 6 kipas angin dinding dan servis 2 kipas lama'), true,
  'A real shared word still matches');
select is(private.shares_word('Jasa Penulisan Dokumen Laporan dan Skripsi',
  'Mengetik ulang dokumen laporan kantor'), true,
  'Dokumen/laporan still match');
select is(private.shares_word('Tukang servis AC, kipas angin',
  'Cat pagar besi tukang ngecat'), false,
  '"tukang" alone is not a shared experience');
select is(private.shares_word('Memasak', 'Masak untuk acara arisan'), true,
  'An affixed word still matches its root');
select is(private.shares_word('Mengecat', 'Cat pagar besi'), true,
  'A word ending in a 3-letter root still matches');

select * from finish();
rollback;
