@echo off
REM ============================================================================
REM Taksu Usada — Ollama lokal untuk Pindai Kemasan
REM ============================================================================
REM Prasyarat: Ollama terpasang (winget install Ollama.Ollama).
REM           Server Ollama sudah jalan di http://localhost:11434.
REM
REM Cara pakai:
REM   1. Buka terminal di folder backend, jalankan script ini.
REM   2. Buka .env, uncomment baris OpenRouter -> Ollama (lihat komentar di .env).
REM   3. Restart php artisan serve.
REM
REM GPU: butuh ~2.5 GB VRAM (RTX 3050 4GB sudah cukup).
REM Time per scan (Qwen2.5-VL 3B Q4, RTX 3050): ~15-30 detik.
REM ============================================================================

echo [1/3] Cek apakah Ollama server sudah jalan di :11434...
curl -s http://localhost:11434/api/version >nul 2>&1
if errorlevel 1 (
    echo Server Ollama belum jalan.
    echo Jalankan dulu:  ollama serve
    echo (biasanya auto-start sebagai service setelah install)
    goto end
)
echo OK.

echo.
echo [2/3] Pull model Qwen2.5-VL 3B (open source, Q4, ~1.9 GB download)...
ollama pull qwen2.5vl:3b-instruct-q4_K_M

echo.
echo [3/3] Test cepat: kirim "Halo" ke model...
curl -s http://localhost:11434/api/generate -d "{\"model\":\"qwen2.5vl:3b-instruct-q4_K_M\",\"prompt\":\"Halo\",\"stream\":false,\"options\":{\"num_predict\":16}}" | findstr /C:"response"
echo.

:end
echo.
echo ===== SELESAI =====
echo.
echo Langkah terakhir (manual):
echo   1. Buka backend\.env
echo   2. Ganti blok OpenRouter dengan (uncomment yang ada tanda #):
echo        TAKSU_AI_DRIVER=openrouter
echo        OPENROUTER_API_KEY=ollama
echo        OPENROUTER_MODEL=qwen2.5vl:3b-instruct-q4_K_M
echo        OPENROUTER_BASE_URL=http://localhost:11434/v1
echo   3. Jalankan ulang: php artisan config:clear && php artisan serve
echo.
echo Sekarang scan label akan diproses lokal tanpa internet.
echo.
pause
