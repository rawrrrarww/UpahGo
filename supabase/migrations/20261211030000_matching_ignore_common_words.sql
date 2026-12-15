-- Ranking reasons (F-AI-04/05/08) counted common Indonesian function words as
-- a shared skill or experience: "Jasa penulisan dokumen dan skripsi" matched
-- "Masak nasi liwet dan lauk" through "dan", so unrelated jobs got +15 and a
-- misleading "pengalaman cocok". Those words are now ignored on both sides;
-- real roots and affixes ("Memasak"/"masak", "Mengecat"/"cat") still match.

create or replace function private.shares_word(p_needle text, p_haystack text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  with stop(words) as (
    select array[
      'dan', 'yang', 'untuk', 'atau', 'dari', 'dengan', 'pada', 'oleh',
      'para', 'juga', 'akan', 'ada', 'ini', 'itu', 'saya', 'kami', 'kita',
      'bisa', 'sudah', 'belum', 'sambil', 'serta', 'agar', 'karena',
      'tidak', 'per', 'jasa', 'kerja', 'bantu', 'bagian', 'sebagai'
    ]
  )
  select exists (
    select 1
    from stop, regexp_split_to_table(lower(coalesce(p_needle, '')), '[^a-z]+') w
    where length(w) >= 3 and w <> all (stop.words) and (
      exists (
        select 1 from regexp_split_to_table(lower(coalesce(p_haystack, '')), '[^a-z]+') h
        where h <> all (stop.words) and (
          strpos(h, w) > 0
          or (length(h) >= 4 and strpos(w, h) > 0)
          or (length(h) = 3 and right(w, 3) = h)
        )
      )
    )
  );
$$;
