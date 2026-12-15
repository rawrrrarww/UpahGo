-- Generic role words ("tukang", "juru", "buruh", ...) also matched across
-- unrelated work: "Tukang servis AC" matched a painting job through its
-- keyword "tukang". They are ignored like the function words.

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
      'tidak', 'per', 'jasa', 'kerja', 'bantu', 'bagian', 'sebagai',
      'tukang', 'juru', 'buruh', 'pekerja', 'pegawai', 'karyawan'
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
