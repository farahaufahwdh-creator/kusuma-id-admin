-- ============================================================
--  Database: Software Evaluasi Pembelajaran
--  Versi    : 1.0
--  Kelompok : 2 - Teknik Informatika, UIN Malang
--  Tanggal  : 2026-03-21
-- ============================================================

CREATE DATABASE IF NOT EXISTS db_evaluasi_pembelajaran
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE db_evaluasi_pembelajaran;

-- ------------------------------------------------------------
-- Tabel 1: MATA_KULIAH
-- Menyimpan data mata kuliah yang diampu dosen.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mata_kuliah (
    id_mk       INT             NOT NULL AUTO_INCREMENT,
    kode_mk     VARCHAR(20)     NOT NULL UNIQUE,   -- contoh: TIF-301
    nama_mk     VARCHAR(100)    NOT NULL,
    sks         TINYINT         NOT NULL DEFAULT 3,
    created_at  TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id_mk)
) ENGINE=InnoDB;


-- ------------------------------------------------------------
-- Tabel 2: BOBOT
-- Menyimpan bobot persentase penilaian per mata kuliah.
-- Relasi ONE-TO-ONE dengan mata_kuliah.
-- Total persen_tugas + persen_uts + persen_uas HARUS = 100.
-- (Validasi ini dilakukan di level aplikasi sesuai REQ-2)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS bobot (
    id_bobot        INT             NOT NULL AUTO_INCREMENT,
    id_mk           INT             NOT NULL UNIQUE,  -- one-to-one
    persen_tugas    DECIMAL(5,2)    NOT NULL DEFAULT 30.00,
    persen_uts      DECIMAL(5,2)    NOT NULL DEFAULT 30.00,
    persen_uas      DECIMAL(5,2)    NOT NULL DEFAULT 40.00,
    updated_at      TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP
                                    ON UPDATE CURRENT_TIMESTAMP,

    PRIMARY KEY (id_bobot),
    CONSTRAINT fk_bobot_mk
        FOREIGN KEY (id_mk) REFERENCES mata_kuliah(id_mk)
        ON DELETE CASCADE ON UPDATE CASCADE,

    -- Constraint: total bobot harus 100%
    CONSTRAINT chk_total_bobot
        CHECK (persen_tugas + persen_uts + persen_uas = 100.00)
) ENGINE=InnoDB;


-- ------------------------------------------------------------
-- Tabel 3: MAHASISWA
-- Menyimpan data mahasiswa. NIM sebagai primary key.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mahasiswa (
    nim             VARCHAR(20)     NOT NULL,
    nama_mahasiswa  VARCHAR(100)    NOT NULL,
    created_at      TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (nim)
) ENGINE=InnoDB;


-- ------------------------------------------------------------
-- Tabel 4: NILAI
-- Tabel utama perhitungan nilai akhir per mahasiswa per MK.
-- Relasi MANY-TO-MANY antara mahasiswa dan mata_kuliah.
-- rata_tugas, nilai_akhir, nilai_huruf dihitung otomatis
-- oleh aplikasi (REQ-4, REQ-5, REQ-6, REQ-7).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS nilai (
    id_nilai        INT             NOT NULL AUTO_INCREMENT,
    nim             VARCHAR(20)     NOT NULL,
    id_mk           INT             NOT NULL,
    rata_tugas      DECIMAL(5,2)    DEFAULT NULL,   -- dihitung dari sub_tugas
    nilai_uts       DECIMAL(5,2)    DEFAULT NULL,   -- 0.00 - 100.00
    nilai_uas       DECIMAL(5,2)    DEFAULT NULL,   -- 0.00 - 100.00
    nilai_akhir     DECIMAL(5,2)    DEFAULT NULL,   -- maks 100 (REQ-6)
    nilai_huruf     CHAR(2)         DEFAULT NULL,   -- A, B+, B, C+, C, D, E
    updated_at      TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP
                                    ON UPDATE CURRENT_TIMESTAMP,

    PRIMARY KEY (id_nilai),
    UNIQUE KEY uq_nilai_mhs_mk (nim, id_mk),        -- satu baris per mahasiswa per MK

    CONSTRAINT fk_nilai_mhs
        FOREIGN KEY (nim) REFERENCES mahasiswa(nim)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT fk_nilai_mk
        FOREIGN KEY (id_mk) REFERENCES mata_kuliah(id_mk)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT chk_nilai_uts
        CHECK (nilai_uts IS NULL OR (nilai_uts >= 0 AND nilai_uts <= 100)),
    CONSTRAINT chk_nilai_uas
        CHECK (nilai_uas IS NULL OR (nilai_uas >= 0 AND nilai_uas <= 100)),
    CONSTRAINT chk_nilai_akhir
        CHECK (nilai_akhir IS NULL OR (nilai_akhir >= 0 AND nilai_akhir <= 100)),
    CONSTRAINT chk_nilai_huruf
        CHECK (nilai_huruf IS NULL OR nilai_huruf IN ('A','B+','B','C+','C','D','E'))
) ENGINE=InnoDB;


-- ------------------------------------------------------------
-- Tabel 5: SUB_TUGAS
-- Menyimpan nilai setiap tugas secara dinamis (REQ-3, REQ-4).
-- Satu record nilai bisa punya N sub-tugas (Tugas 1, 2, dst).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sub_tugas (
    id_sub_tugas    INT             NOT NULL AUTO_INCREMENT,
    id_nilai        INT             NOT NULL,
    urutan          TINYINT         NOT NULL,   -- nomor urut tugas (1, 2, 3, ...)
    nilai           DECIMAL(5,2)    NOT NULL,   -- 0.00 - 100.00

    PRIMARY KEY (id_sub_tugas),
    UNIQUE KEY uq_sub_tugas_urutan (id_nilai, urutan),  -- tidak boleh duplikat urutan

    CONSTRAINT fk_sub_tugas_nilai
        FOREIGN KEY (id_nilai) REFERENCES nilai(id_nilai)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT chk_sub_tugas_nilai
        CHECK (nilai >= 0 AND nilai <= 100)
) ENGINE=InnoDB;


-- ============================================================
--  CONTOH DATA (OPSIONAL - hapus jika tidak diperlukan)
-- ============================================================

-- Mata kuliah
INSERT INTO mata_kuliah (kode_mk, nama_mk, sks) VALUES
    ('TIF-301', 'Pemrograman Web', 3),
    ('TIF-401', 'Basis Data', 3);

-- Bobot penilaian (total harus = 100)
INSERT INTO bobot (id_mk, persen_tugas, persen_uts, persen_uas) VALUES
    (1, 30.00, 30.00, 40.00),
    (2, 40.00, 30.00, 30.00);

-- Mahasiswa
INSERT INTO mahasiswa (nim, nama_mahasiswa) VALUES
    ('220101001', 'Ahmad Fauzi'),
    ('220101002', 'Siti Rahayu'),
    ('220101003', 'Budi Santoso');

-- Nilai (nilai_akhir dan nilai_huruf diisi oleh aplikasi setelah kalkulasi)
INSERT INTO nilai (nim, id_mk, nilai_uts, nilai_uas) VALUES
    ('220101001', 1, 78.00, 85.00),
    ('220101002', 1, 82.00, 88.00),
    ('220101003', 1, 65.00, 70.00);

-- Sub tugas (Tugas 1 dan Tugas 2 untuk setiap mahasiswa di MK 1)
INSERT INTO sub_tugas (id_nilai, urutan, nilai) VALUES
    (1, 1, 80.00),  -- Ahmad Tugas 1
    (1, 2, 85.00),  -- Ahmad Tugas 2
    (2, 1, 90.00),  -- Siti Tugas 1
    (2, 2, 88.00),  -- Siti Tugas 2
    (3, 1, 70.00),  -- Budi Tugas 1
    (3, 2, 68.00);  -- Budi Tugas 2


-- ============================================================
--  VIEW: Rekap nilai lengkap (untuk ekspor Excel - REQ-9)
-- ============================================================
CREATE OR REPLACE VIEW v_rekap_nilai AS
SELECT
    mk.kode_mk                          AS 'Kode Matakuliah',
    mhs.nim                             AS 'NIM',
    mhs.nama_mahasiswa                  AS 'Nama Mahasiswa',
    ROUND(n.rata_tugas, 2)              AS 'Nilai Tugas',
    CONCAT(b.persen_tugas, '%')         AS 'Prosentase Nilai Tugas',
    ROUND(n.nilai_uts, 2)               AS 'Nilai UTS',
    CONCAT(b.persen_uts, '%')           AS 'Prosentase Nilai UTS',
    ROUND(n.nilai_uas, 2)               AS 'Nilai UAS',
    CONCAT(b.persen_uas, '%')           AS 'Prosentase Nilai UAS',
    ROUND(n.nilai_akhir, 2)             AS 'Nilai Akhir Angka',
    n.nilai_huruf                       AS 'Nilai Huruf Akhir'
FROM nilai n
JOIN mahasiswa  mhs ON mhs.nim    = n.nim
JOIN mata_kuliah mk  ON mk.id_mk  = n.id_mk
JOIN bobot       b   ON b.id_mk   = n.id_mk
ORDER BY mk.kode_mk, mhs.nim;
